import 'engine.dart';

/// TDLib through `dart:ffi`. Not available on this platform.
final class TdFfiTransport extends TdTransport {
  /// Throws [UnsupportedError]: this platform has no `dart:ffi`.
  TdFfiTransport() {
    throw UnsupportedError('TdFfiTransport needs dart:ffi');
  }

  @override
  Future<void> start(
    void Function(List<TdEvent> events) onEvents,
    void Function(Object error) onError,
  ) => throw UnsupportedError('TdFfiTransport needs dart:ffi');

  @override
  int createClientId() => throw UnsupportedError('TdFfiTransport');

  @override
  void send(int clientId, String request) =>
      throw UnsupportedError('TdFfiTransport');

  @override
  Future<void> close() async {}
}
