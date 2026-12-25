import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import '../tdclient/platform_interfaces/web_interop.dart';
import 'engine.dart';

/// The default transport on this platform.
TdTransport createDefaultTransport() => TdwebTransport();

/// TDLib on the web: tdweb, TDLib compiled to WebAssembly, on the page's main
/// thread.
///
/// Copy the files in this package's `data/web_pkg` to the app's `web/`
/// folder and load `tdlib.js` in `index.html` before `flutter_bootstrap.js`.
/// Pass [databaseDirectory] and [filesDirectory] to `setTdlibParameters`:
/// tdweb keeps the database in IndexedDB, saved every 5 seconds.
final class TdwebTransport extends TdTransport {
  /// Creates the transport. [start] loads tdweb.
  TdwebTransport();

  TdWebPlatform? _td;
  void Function(List<TdEvent> events)? _onEvents;
  Timer? _timer;
  bool _closed = false;

  /// tdweb's persistent directory, for `setTdlibParameters`.
  String get databaseDirectory => _td?.databaseDirectory ?? '/tdlib/dbfs';

  /// tdweb's directory for downloaded files, for `setTdlibParameters`.
  String get filesDirectory => _td?.filesDirectory ?? '/tdlib/inboundfs';

  @override
  Future<void> start(
    void Function(List<TdEvent> events) onEvents,
    void Function(Object error) onError,
  ) async {
    final td = TdWebPlatform();
    await td.init().toDart;
    _td = td;
    _onEvents = onEvents;
    // Receive as soon as the network has something, as tdweb's own worker
    // does.
    final module = (td as JSObject)['TdModule'] as JSObject?;
    final websocket = module?['websocket'] as JSObject?;
    if (websocket != null) {
      for (final name in const [
        'error',
        'open',
        'listen',
        'connection',
        'message',
        'close',
      ]) {
        websocket.callMethod(
          'on'.toJS,
          name.toJS,
          ((JSAny? _) => _receiveSoon()).toJS,
        );
      }
    }
    _receive();
  }

  @override
  int createClientId() => _td!.tdCreate();

  @override
  void send(int clientId, String request) {
    _td!.tdSend(clientId, request);
    _receiveSoon();
  }

  @override
  String? execute(String request) => _td?.tdExecute(request);

  @override
  Future<void> close() async {
    _closed = true;
    _timer?.cancel();
  }

  void _receive() {
    _timer?.cancel();
    _timer = null;
    final td = _td;
    if (td == null || _closed) return;
    final batch = <TdEvent>[];
    while (true) {
      // tdweb returns an empty string when nothing is waiting.
      final raw = td.tdReceive();
      if (raw == null || raw.isEmpty) break;
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) continue;
      final event = TdEvent.fromJson(json, demand);
      if (event != null) batch.add(event);
    }
    if (batch.isNotEmpty) _onEvents?.call(batch);
    _receiveIn(td.tdGetTimeout().toDouble());
  }

  void _receiveSoon() => _receiveIn(0.001);

  void _receiveIn(double seconds) {
    if (_closed) return;
    // At most a second: TDLib doesn't shorten its timeout while closing.
    final micros = (seconds * 1e6).clamp(1000, 1e6).toInt();
    _timer?.cancel();
    _timer = Timer(Duration(microseconds: micros), _receive);
  }
}
