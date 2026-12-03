part of 'engine.dart';

/// TDLib in this process. It owns the transport and the single receive loop
/// TDLib allows, creates a [TdClient] per account, and routes every event to
/// its client in the order TDLib produced it.
///
/// ```dart
/// final tdlib = await Tdlib.start();
/// final client = tdlib.createClient();
/// ```
final class Tdlib {
  Tdlib._(this.transport, this._observer);

  static Tdlib? _instance;
  static Future<Tdlib>? _starting;

  /// The running instance, once [start] has completed.
  static Tdlib? get instance => _instance;

  /// Starts TDLib, or returns the instance that is already running.
  ///
  /// * [transport]: how to reach TDLib. Defaults to `TdFfiTransport` on
  ///   native platforms and `TdwebTransport` on the web. A second call with a
  ///   different transport throws [StateError].
  /// * [onEvent]: called with every event of every client as JSON, replies
  ///   included, in TDLib's order and before anything else sees the event.
  ///   Use it to build caches or your own listener registry. It costs a JSON
  ///   copy of each event.
  /// * [logVerbosityLevel]: TDLib's internal log level (0 = fatal errors
  ///   only, 1 = errors). Higher levels cost CPU and disk.
  /// * [checkVersion]: throw [TdVersionMismatchException] when the TDLib
  ///   library isn't the one this package's API was generated for. Turn it
  ///   off only for a custom build whose schema you know matches.
  /// * [staleClientIds]: client ids from an earlier run in this process to
  ///   close first (see [liveClientIds]).
  static Future<Tdlib> start({
    TdTransport? transport,
    void Function(TdJson event)? onEvent,
    int logVerbosityLevel = 1,
    bool checkVersion = true,
    Iterable<int> staleClientIds = const [],
  }) {
    final running = _instance;
    if (running != null) {
      if (transport != null && !identical(transport, running.transport)) {
        throw StateError('TDLib is already running with another transport');
      }
      return Future.value(running);
    }
    return _starting ??= _start(
      transport ?? createDefaultTransport(),
      onEvent,
      logVerbosityLevel,
      checkVersion,
      staleClientIds,
    ).whenComplete(() => _starting = null);
  }

  static Future<Tdlib> _start(
    TdTransport transport,
    void Function(TdJson event)? onEvent,
    int logVerbosityLevel,
    bool checkVersion,
    Iterable<int> staleClientIds,
  ) async {
    final tdlib = Tdlib._(transport, onEvent);
    transport.updateDemand(tdlib._demand());
    await transport.start(tdlib._deliver, tdlib._fail);
    try {
      transport.execute(
        jsonEncode({
          '@type': 'setLogVerbosityLevel',
          'new_verbosity_level': logVerbosityLevel,
        }),
      );
      if (checkVersion) tdlib._checkVersion();
    } catch (_) {
      await transport.close();
      rethrow;
    }
    for (final id in staleClientIds) {
      // TDLib closes these clients; their replies go nowhere.
      transport.send(id, '{"@type":"close"}');
    }
    return _instance = tdlib;
  }

  /// How this instance reaches TDLib.
  final TdTransport transport;

  final void Function(TdJson event)? _observer;
  final Map<int, TdClient> _clients = {};
  final Map<int, _Pending> _pending = {};
  final StreamController<Object> _errors = StreamController.broadcast();
  int _lastRequest = 0;
  TdObject Function(TdJson json)? _decoder;
  bool _rawUpdates = false;
  Set<String>? _updateTypes;
  bool _receiving = true;
  bool _closed = false;

  /// Failures that belong to no single request, such as the transport
  /// stopping ([TdTransportException]) or an [onEvent] callback throwing.
  Stream<Object> get errors => _errors.stream;

  /// Clients that are not closed yet.
  Iterable<TdClient> get clients => _clients.values;

  /// Ids of the clients that are not closed yet. Save them and pass them as
  /// `staleClientIds` to the next [start] in the same process (after a hot
  /// restart, or a new Flutter engine) so TDLib closes the old clients.
  List<int> get liveClientIds => _clients.keys.toList();

  /// Whether the transport is receiving.
  bool get isReceiving => _receiving;

  /// Raw JSON calls that belong to no client.
  TdlibRaw get raw => TdlibRaw._(this);

  /// Creates a TDLib client: one account with its own database directory.
  ///
  /// TDLib starts it on its first request, which this sends (an untracked
  /// `getOption`), so `updateAuthorizationState` with
  /// `authorizationStateWaitTdlibParameters` follows.
  TdClient createClient() {
    if (_closed) throw StateError('Tdlib is closed');
    final client = TdClient._(this, transport.createClientId());
    _clients[client.id] = client;
    transport.send(client.id, '{"@type":"getOption","name":"version"}');
    return client;
  }

  /// Limits which update types are delivered at all; null (the default)
  /// delivers every type. Other types are dropped before decoding, which
  /// saves CPU when an app needs only a few. Authorization, option and
  /// connection-state updates always pass.
  ///
  /// An update dropped here is gone: after adding a type, read its current
  /// state from TDLib (e.g. `getChat`) before relying on its updates.
  void setUpdateFilter(Set<String>? updateTypes) {
    _updateTypes = updateTypes == null ? null : Set.unmodifiable(updateTypes);
    transport.updateDemand(_demand());
  }

  /// Starts receiving again after the transport stopped (e.g. the OS froze a
  /// backgrounded Android app). Safe to call at any time.
  Future<void> resume() async {
    if (_closed || _receiving) return;
    await transport.resume();
    _receiving = true;
  }

  /// Closes every client, waits until TDLib reports each one closed, then
  /// closes the transport. Wrap it in `.timeout(...)` to limit the wait.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await Future.wait([for (final client in clients.toList()) client.close()]);
    _failPending(const TdClientClosedException(0));
    await transport.close();
    await _errors.close();
    if (identical(_instance, this)) _instance = null;
  }

  // Replies to typed requests get even extras, replies to raw requests odd
  // ones, so a transport knows which to decode (see TdEventDemand).
  int _newExtra({required bool typed}) => ++_lastRequest * 2 + (typed ? 0 : 1);

  void _useDecoder(TdObject Function(TdJson json) decoder) {
    if (_decoder != null) return;
    _decoder = decoder;
    transport.updateDemand(_demand());
  }

  void _wantRawUpdates() {
    if (_rawUpdates) return;
    _rawUpdates = true;
    transport.updateDemand(_demand());
  }

  TdEventDemand _demand() => TdEventDemand(
    decoder: _decoder,
    typedUpdates: _decoder != null,
    rawUpdates: _rawUpdates,
    observed: _observer != null,
    updateTypes: _updateTypes,
  );

  void _checkVersion() {
    String option(String name) {
      final result = transport.execute(
        jsonEncode({'@type': 'getOption', 'name': name}),
      );
      if (result == null) return '';
      final value = jsonDecode(result);
      return value is TdJson ? value.str('value') ?? '' : '';
    }

    final version = option('version');
    if (version.isEmpty) return; // the transport can't execute synchronously
    final commit = option('commit_hash');
    // Builds made outside a git checkout report e.g. "GITDIR-NOTFOUND";
    // only the version can be checked then.
    final knownCommit = RegExp(r'^[0-9a-f]{40}$').hasMatch(commit);
    if (version != tdlibVersion ||
        (knownCommit && !tdlibCompatibleCommits.contains(commit))) {
      throw TdVersionMismatchException(
        nativeVersion: version,
        nativeCommit: commit,
      );
    }
  }

  void _deliver(List<TdEvent> events) {
    for (final event in events) {
      _route(event);
    }
  }

  void _route(TdEvent event) {
    final json = event.json;
    final observer = _observer;
    if (observer != null && json != null) {
      try {
        observer(json);
      } catch (error) {
        if (!_errors.isClosed) _errors.add(error);
      }
    }

    final extra = event.extra;
    if (extra != null) {
      // A reply. It never reaches the update streams, also when its request
      // already timed out or was sent by another client.
      final pending = _pending[extra];
      if (pending != null && pending.clientId == event.clientId) {
        _pending.remove(extra);
        pending.completer.complete(event);
      }
      return;
    }
    if (!event.isUpdate) return; // the reply to an untracked send
    _clients[event.clientId]?._handle(event);
  }

  void _fail(Object error) {
    _receiving = false;
    final failure = error is TdTransportException
        ? error
        : TdTransportException('$error');
    _failPending(failure);
    if (!_errors.isClosed) _errors.add(failure);
  }

  void _failPending(Object error) {
    final pending = _pending.values.toList();
    _pending.clear();
    for (final p in pending) {
      if (!p.completer.isCompleted) p.completer.completeError(error);
    }
  }
}

/// Raw JSON calls that belong to no client: `tdlib.raw.execute(...)`.
extension type TdlibRaw._(Tdlib _tdlib) {
  /// Runs a request synchronously through TDLib's `td_execute` and returns
  /// TDLib's answer, an `error` object included. Only requests TDLib
  /// documents as "can be called synchronously" work.
  ///
  /// Throws [UnsupportedError] when the transport can't execute
  /// synchronously.
  TdJson execute(TdJson request) {
    final result = _tdlib.transport.execute(jsonEncode(request));
    if (result == null) {
      throw UnsupportedError(
        '${_tdlib.transport.runtimeType} cannot execute synchronously',
      );
    }
    return jsonDecode(result) as TdJson;
  }
}

final class _Pending {
  _Pending(this.clientId);

  final int clientId;
  final Completer<TdEvent> completer = Completer();
}
