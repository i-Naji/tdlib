import 'engine.dart';

/// TDLib on the web through tdweb. Not available on this platform.
final class TdwebTransport extends TdTransport {
  /// Throws [UnsupportedError]: tdweb runs only in a browser.
  TdwebTransport() {
    throw UnsupportedError('TdwebTransport runs only on the web');
  }

  /// tdweb's persistent directory.
  String get databaseDirectory => throw UnsupportedError('TdwebTransport');

  /// tdweb's directory for downloaded files.
  String get filesDirectory => throw UnsupportedError('TdwebTransport');

  @override
  Future<void> start(
    void Function(List<TdEvent> events) onEvents,
    void Function(Object error) onError,
  ) => throw UnsupportedError('TdwebTransport runs only on the web');

  @override
  int createClientId() => throw UnsupportedError('TdwebTransport');

  @override
  void send(int clientId, String request) =>
      throw UnsupportedError('TdwebTransport');

  @override
  Future<void> close() async {}
}
