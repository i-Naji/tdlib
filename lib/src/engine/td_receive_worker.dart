// The receive isolate of TdFfiTransport: the only caller of td_receive in
// the process.
//
// It reads each event's "@type" from TDLib's raw bytes and drops filtered
// updates without decoding them. It decodes the rest straight from TDLib's
// buffer, builds typed objects where the demand asks for them, and sends
// small batches of TdEvents to the transport. The UI isolate then only
// routes them.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../tdclient/tdjson_bindings.dart' show tdReceiveRaw;
import 'engine.dart';

/// Start-up settings for [tdReceiveWorkerMain].
final class TdReceiveWorkerConfig {
  /// Creates worker settings.
  const TdReceiveWorkerConfig({
    required this.events,
    required this.demand,
    this.idleTimeoutSeconds = 1.0,
    this.batchLimit = 16,
    this.batchWindowMicros = 2000,
  });

  /// Where the worker posts messages: first its control [SendPort], then
  /// `List<TdEvent>` batches, and a [TdReceiveFatal] if td_receive throws.
  final SendPort events;

  /// The demand when the worker starts. Later ones arrive on the control
  /// port.
  final TdEventDemand demand;

  /// How long td_receive may block while nothing is buffered. Also the
  /// longest a stop request waits.
  final double idleTimeoutSeconds;

  /// Most events per batch.
  final int batchLimit;

  /// Longest time, in microseconds, an event waits in a partial batch.
  final int batchWindowMicros;
}

/// The worker's last message when td_receive throws.
final class TdReceiveFatal {
  /// Creates the message.
  const TdReceiveFatal(this.error);

  /// What td_receive threw.
  final String error;
}

/// Control message that stops the worker.
const String tdReceiveStop = 'stop';

final Converter<List<int>, Object?> _utf8Json = const Utf8Decoder().fuse(
  const JsonDecoder(),
);

// `{"@type":"` as bytes. TDLib writes "@type" first; an event that doesn't
// start this way is decoded in full, without filtering.
const List<int> _typePrefix = [
  0x7B, 0x22, 0x40, 0x74, 0x79, 0x70, 0x65, 0x22, 0x3A, 0x22, //
];

/// Reads the "@type" value from the start of a TDLib JSON event, or null.
String? peekType(Uint8List bytes) {
  const start = 10; // _typePrefix.length
  if (bytes.length <= start) return null;
  for (var i = 0; i < start; i++) {
    if (bytes[i] != _typePrefix[i]) return null;
  }
  for (var end = start; end < bytes.length && end < start + 96; end++) {
    if (bytes[end] == 0x22) return String.fromCharCodes(bytes, start, end);
  }
  return null;
}

/// Isolate entry point: `Isolate.spawn(tdReceiveWorkerMain, config)`.
Future<void> tdReceiveWorkerMain(TdReceiveWorkerConfig config) async {
  var demand = config.demand;
  var stopped = false;
  final control = ReceivePort('TDLib receive control');
  control.listen((message) {
    if (message is TdEventDemand) demand = message;
    if (message == tdReceiveStop) stopped = true;
  });
  config.events.send(control.sendPort);

  // Lets queued control messages run between blocking td_receive calls.
  Future<void> yieldToEventLoop() => Future<void>.delayed(Duration.zero);

  var batch = <TdEvent>[];
  final buffered = Stopwatch();
  var sinceYield = 0;

  void flush() {
    if (batch.isEmpty) return;
    config.events.send(batch);
    batch = <TdEvent>[];
    buffered
      ..stop()
      ..reset();
  }

  while (!stopped) {
    final Pointer<Utf8> pointer;
    try {
      // Block only when nothing is buffered, so a partial batch isn't delayed.
      pointer = tdReceiveRaw(batch.isEmpty ? config.idleTimeoutSeconds : 0.0);
    } catch (e) {
      flush();
      config.events.send(TdReceiveFatal('$e'));
      break;
    }

    if (pointer == nullptr) {
      flush();
      await yieldToEventLoop();
      sinceYield = 0;
      continue;
    }

    // A view of TDLib's buffer, valid until the next td_receive call.
    final bytes = pointer.cast<Uint8>().asTypedList(pointer.length);
    final type = peekType(bytes);
    TdEvent? event;
    if (type == null || demand.accepts(type)) {
      Object? json;
      try {
        json = _utf8Json.convert(bytes);
      } on FormatException {
        json = null; // not JSON; nothing in TDLib's contract sends this
      }
      if (json is Map<String, dynamic>) event = TdEvent.fromJson(json, demand);
    }

    if (event == null) {
      // Dropped. Still yield now and then, so a flood of dropped updates
      // can't starve control messages.
      if (++sinceYield >= 256) {
        flush();
        await yieldToEventLoop();
        sinceYield = 0;
      }
      continue;
    }

    batch.add(event);
    if (!buffered.isRunning) buffered.start();
    if (batch.length >= config.batchLimit ||
        buffered.elapsedMicroseconds >= config.batchWindowMicros) {
      flush();
      await yieldToEventLoop();
      sinceYield = 0;
    }
  }

  flush();
  control.close();
}
