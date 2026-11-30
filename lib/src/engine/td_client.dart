part of 'engine.dart';

/// One TDLib client: an account with its own database directory. Create it
/// with [Tdlib.createClient].
///
/// [raw] sends and receives TDLib JSON. `package:tdlib/tdlib.dart` adds the
/// typed calls: `api`, `invoke`, `send`, `updates`, `on` and
/// `authorizationStates`.
final class TdClient {
  TdClient._(this.tdlib, this.id);

  /// The [Tdlib] this client belongs to.
  final Tdlib tdlib;

  /// TDLib's client id.
  final int id;

  late final StreamController<TdJson> _raw = StreamController.broadcast(
    sync: true,
    onListen: tdlib._wantRawUpdates,
  );
  final StreamController<Update> _typed = StreamController.broadcast(
    sync: true,
  );
  final Completer<void> _closed = Completer();
  TdEvent? _authorization;

  /// Raw JSON requests and updates.
  TdClientRaw get raw => TdClientRaw._(this);

  /// Whether TDLib reported `authorizationStateClosed` for this client.
  bool get isClosed => _closed.isCompleted;

  /// Completes when this client is closed.
  Future<void> get done => _closed.future;

  /// Asks TDLib to close this client and waits for `authorizationStateClosed`.
  /// Pending requests fail with [TdClientClosedException] and the update
  /// streams end. The database stays on disk. Wrap it in `.timeout(...)` to
  /// limit the wait.
  Future<void> close() async {
    if (isClosed) return;
    _sendJson('{"@type":"close"}');
    await done;
  }

  void _sendJson(String request) {
    if (isClosed) throw TdClientClosedException(id);
    tdlib.transport.send(id, request);
  }

  Future<TdEvent> _track(int extra, String request) {
    if (isClosed) return Future.error(TdClientClosedException(id));
    if (!tdlib._receiving) {
      return Future.error(const TdTransportException('not receiving'));
    }
    final pending = _Pending(id);
    tdlib._pending[extra] = pending;
    try {
      tdlib.transport.send(id, request);
    } catch (error) {
      tdlib._pending.remove(extra);
      return Future.error(error);
    }
    return pending.completer.future;
  }

  void _handle(TdEvent event) {
    if (event.type == 'updateAuthorizationState') _authorization = event;
    final json = event.json;
    if (json != null && _raw.hasListener) _raw.add(json);
    if (_typed.hasListener) {
      final decoder = tdlib._decoder;
      final object =
          event.object ??
          (json != null && decoder != null ? decoder(json) : null);
      if (object is Update) _typed.add(object);
    }
    if (event.authorizationState == 'authorizationStateClosed') _markClosed();
  }

  void _markClosed() {
    if (isClosed) return;
    _closed.complete();
    tdlib._clients.remove(id);
    final mine = [
      for (final entry in tdlib._pending.entries)
        if (entry.value.clientId == id) entry.key,
    ];
    for (final extra in mine) {
      tdlib._pending
          .remove(extra)
          ?.completer
          .completeError(TdClientClosedException(id));
    }
    _raw.close();
    _typed.close();
  }
}

/// Raw JSON requests and updates of a [TdClient]: `client.raw`.
extension type TdClientRaw._(TdClient _client) {
  /// Sends [request] and completes with TDLib's reply, an `error` object
  /// included. The engine adds `@extra`; a request that already has
  /// `@extra` or `@client_id` throws [ArgumentError].
  Future<TdJson> invoke(TdJson request) {
    _check(request);
    final extra = _client.tdlib._newExtra(typed: false);
    return _client
        ._track(extra, jsonEncode({...request, '@extra': extra}))
        .then((event) => event.json ?? event.object!.toJson());
  }

  /// Sends [request] and keeps nothing; its reply goes to the `onEvent`
  /// observer only.
  void send(TdJson request) {
    _check(request);
    _client._sendJson(jsonEncode(request));
  }

  /// This client's updates as JSON, in TDLib's order. Listeners run
  /// synchronously while events are routed, so keep them quick.
  Stream<TdJson> get updates => _client._raw.stream;

  /// The last `authorization_state` TDLib reported, e.g.
  /// `{"@type": "authorizationStateReady"}`.
  TdJson? get authorizationState =>
      _client._authorization?.json?['authorization_state'] as TdJson?;

  static void _check(TdJson request) {
    if (request.containsKey('@extra') || request.containsKey('@client_id')) {
      throw ArgumentError.value(
        request,
        'request',
        'must not contain @extra or @client_id; the engine sets them',
      );
    }
  }
}
