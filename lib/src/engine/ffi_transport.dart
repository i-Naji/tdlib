import 'dart:async';
import 'dart:isolate';

import '../tdclient/tdjson_bindings.dart' as tdjson;
import 'engine.dart';
import 'td_receive_worker.dart';

/// The default transport on this platform.
TdTransport createDefaultTransport() => TdFfiTransport();

/// TDLib through `dart:ffi`, on Android, iOS, macOS, Linux and Windows.
///
/// The library comes from this package's build hook. One background isolate
/// is the process's only caller of `td_receive`. It decodes events there,
/// typed objects included, and hands them over in small batches, so the UI
/// isolate only routes them.
final class TdFfiTransport extends TdTransport {
  /// Creates the transport. [start] spawns the receive isolate.
  TdFfiTransport();

  void Function(List<TdEvent> events)? _onEvents;
  void Function(Object error)? _onError;
  ReceivePort? _events;
  SendPort? _control;
  Isolate? _worker;
  int _generation = 0;
  bool _receiving = false;
  bool _closed = false;

  @override
  Future<void> start(
    void Function(List<TdEvent> events) onEvents,
    void Function(Object error) onError,
  ) async {
    _onEvents = onEvents;
    _onError = onError;
    await _spawn();
  }

  @override
  int createClientId() => tdjson.tdCreateClientId();

  @override
  void send(int clientId, String request) =>
      tdjson.tdSendJson(clientId, request);

  @override
  String? execute(String request) => tdjson.tdExecuteJson(request);

  @override
  void updateDemand(TdEventDemand demand) {
    super.updateDemand(demand);
    _control?.send(demand);
  }

  @override
  Future<void> resume() async {
    if (_closed || _receiving) return;
    await _spawn();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final worker = _worker;
    _worker = null;
    _receiving = false;
    _generation++; // the exit below is expected
    if (worker != null) {
      final exited = ReceivePort();
      worker.addOnExitListener(exited.sendPort);
      _control?.send(tdReceiveStop);
      // The worker stops after its current td_receive returns (about 1 s).
      await exited.first.timeout(
        const Duration(seconds: 3),
        onTimeout: () => worker.kill(priority: Isolate.immediate),
      );
      exited.close();
    }
    _events?.close();
    _events = null;
    _control = null;
  }

  Future<void> _spawn() async {
    final generation = ++_generation;
    final events = ReceivePort('TDLib events');
    final exits = ReceivePort('TDLib receive exit');
    final control = Completer<SendPort>();
    _events?.close();
    _events = events;
    exits.listen((_) {
      exits.close();
      // An exit nobody asked for: report it so pending requests fail.
      if (generation == _generation && _receiving) {
        _receiving = false;
        _onError?.call(const TdTransportException('receive isolate exited'));
      }
    });
    events.listen((message) {
      if (generation != _generation) return; // a replaced worker
      switch (message) {
        case final List<TdEvent> batch:
          _onEvents?.call(batch);
        case final SendPort port:
          if (!control.isCompleted) control.complete(port);
        case final TdReceiveFatal fatal:
          _receiving = false;
          _generation++; // its exit is expected now
          _onError?.call(TdTransportException(fatal.error));
      }
    });
    _worker = await Isolate.spawn(
      tdReceiveWorkerMain,
      TdReceiveWorkerConfig(events: events.sendPort, demand: demand),
      debugName: 'TDLib receive',
      errorsAreFatal: true,
      onExit: exits.sendPort,
    );
    _control = await control.future;
    _control!.send(demand); // whatever changed while it started
    _receiving = true;
  }
}
