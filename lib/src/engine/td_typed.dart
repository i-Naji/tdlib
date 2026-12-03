part of 'engine.dart';

// The typed layer: generated classes in, generated classes out. Using any of
// it hands TDLib's decoder to the transport, so events are decoded where the
// transport decodes them (the receive isolate on native platforms).

/// Decodes a TDLib JSON object; an update of a type this API doesn't know
/// becomes [UndecodedUpdate], so update streams only carry [Update]s.
TdObject _decode(TdJson json) {
  final object = convertMapToObject(json);
  final type = json['@type'];
  if (object is! Update && type is String && type.startsWith('update')) {
    return UndecodedUpdate(json);
  }
  return object;
}

R _result<R extends TdObject>(TdEvent event, TdFunction<R> request) {
  final json = event.json;
  final object = event.object ?? (json != null ? _decode(json) : null);
  if (object is TdError) throw TdException(object, request);
  if (object is R) return object;
  throw TdUnexpectedResponseException(object, request);
}

/// Typed requests and updates of a [TdClient].
extension TdClientTyped on TdClient {
  /// Sends [request] and completes with TDLib's result. Throws [TdException]
  /// when TDLib answers with an error, and [TdClientClosedException] when the
  /// client closes first.
  ///
  /// There is no timeout: TDLib answers every request. To stop waiting, use
  /// `client.invoke(request).timeout(...)`; the request still runs in TDLib.
  Future<R> invoke<R extends TdObject>(TdFunction<R> request) {
    tdlib._useDecoder(_decode);
    final extra = tdlib._newExtra(typed: true);
    final String json;
    try {
      json = jsonEncode(request.toJson(extra));
    } catch (error) {
      return Future.error(error);
    }
    return _track(extra, json).then((event) => _result(event, request));
  }

  /// Sends [request] and keeps nothing: no pending entry, no decoding. Its
  /// reply goes to the `onEvent` observer only.
  void send(TdFunction request) => _sendJson(jsonEncode(request.toJson()));

  /// This client's updates, in TDLib's order. Listeners run synchronously
  /// while events are routed, so keep them quick.
  Stream<Update> get updates {
    tdlib._useDecoder(_decode);
    return _typed.stream;
  }

  /// Updates of type [U] only, e.g. `client.on<UpdateNewMessage>()`.
  Stream<U> on<U extends Update>() =>
      updates.where((update) => update is U).cast<U>();

  /// The last authorization state TDLib reported, if any.
  AuthorizationState? get authorizationState {
    final event = _authorization;
    if (event == null) return null;
    final json = event.json;
    final object = event.object ?? (json != null ? _decode(json) : null);
    return object is UpdateAuthorizationState
        ? object.authorizationState
        : null;
  }

  /// The current authorization state, if TDLib reported one, then every
  /// change. Safe to subscribe late, e.g. in a widget's `initState`. Ends
  /// when the client closes.
  Stream<AuthorizationState> get authorizationStates {
    tdlib._useDecoder(_decode);
    StreamSubscription<UpdateAuthorizationState>? subscription;
    late final StreamController<AuthorizationState> controller;
    controller = StreamController<AuthorizationState>(
      onListen: () {
        // Synchronous, so no update can slip in between these two steps.
        final current = authorizationState;
        if (current != null) controller.add(current);
        if (isClosed) {
          controller.close();
          return;
        }
        subscription = on<UpdateAuthorizationState>().listen(
          (update) => controller.add(update.authorizationState),
          onError: controller.addError,
          onDone: controller.close,
        );
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }
}

/// Typed synchronous requests.
extension TdlibTyped on Tdlib {
  /// Runs [request] synchronously through TDLib's `td_execute`. Only requests
  /// with [TdFunction.canBeCalledSynchronously] work. Throws [TdException]
  /// when TDLib answers with an error, and [UnsupportedError] when the
  /// transport can't execute synchronously.
  R execute<R extends TdObject>(TdFunction<R> request) {
    final result = transport.execute(jsonEncode(request.toJson()));
    if (result == null) {
      throw UnsupportedError(
        '${transport.runtimeType} cannot execute synchronously',
      );
    }
    final object = _decode(jsonDecode(result) as TdJson);
    if (object is TdError) throw TdException(object, request);
    if (object is R) return object;
    throw TdUnexpectedResponseException(object, request);
  }
}
