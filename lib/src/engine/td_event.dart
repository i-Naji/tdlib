part of 'engine.dart';

/// Updates the engine relies on itself. They are always delivered.
const Set<String> _alwaysKept = {
  'updateAuthorizationState',
  'updateOption',
  'updateConnectionState',
};

/// What the engine needs from TDLib's events at the moment, so a transport
/// can skip work it would throw away. [Tdlib] hands a new value to
/// [TdTransport.updateDemand] whenever it changes.
///
/// Replies to typed requests carry an even `@extra` and are decoded into
/// typed objects; replies to raw requests carry an odd one and stay JSON.
final class TdEventDemand {
  /// Creates a demand.
  const TdEventDemand({
    this.decoder,
    this.typedUpdates = false,
    this.rawUpdates = false,
    this.observed = false,
    this.updateTypes,
  });

  /// Builds a typed object from JSON. Null until the typed layer is used.
  final TdObject Function(TdJson json)? decoder;

  /// Whether updates are wanted as typed objects.
  final bool typedUpdates;

  /// Whether updates are wanted as JSON.
  final bool rawUpdates;

  /// Whether an observer sees every event as JSON.
  final bool observed;

  /// The update types to deliver; null delivers every type. See
  /// [Tdlib.setUpdateFilter].
  final Set<String>? updateTypes;

  /// Whether an event of [type] is delivered at all. Replies always are.
  bool accepts(String type) {
    final wanted = updateTypes;
    return wanted == null ||
        !type.startsWith('update') ||
        _alwaysKept.contains(type) ||
        wanted.contains(type);
  }
}

/// One event from TDLib: an update, or the reply to a request.
///
/// A transport turns each JSON object it receives into an event with
/// [TdEvent.fromJson], which decodes and keeps only what the current
/// [TdEventDemand] asks for.
final class TdEvent {
  /// Creates an event.
  const TdEvent({
    required this.type,
    required this.clientId,
    this.extra,
    this.authorizationState,
    this.json,
    this.object,
  });

  /// Builds the event for [json], or returns null when nothing in the engine
  /// needs it (an update type that was filtered out, or one nobody listens
  /// to).
  static TdEvent? fromJson(TdJson json, TdEventDemand demand) {
    final type = json['@type'];
    if (type is! String || !demand.accepts(type)) return null;
    final rawClientId = json['@client_id'];
    final rawExtra = json['@extra'];
    final extra = rawExtra is int ? rawExtra : null;
    final isUpdate = type.startsWith('update');
    final isAuthorization = type == 'updateAuthorizationState';
    final decoder = demand.decoder;

    final typed =
        decoder != null &&
        (extra != null
            ? extra.isEven
            : isUpdate && (demand.typedUpdates || _alwaysKept.contains(type)));
    final raw =
        demand.observed ||
        isAuthorization ||
        (extra != null ? !typed : isUpdate && demand.rawUpdates);
    if (!typed && !raw) return null;

    // A decoder failure keeps the JSON instead, so the error surfaces where
    // the event is used and the receive loop keeps running.
    TdObject? object;
    if (typed) {
      try {
        object = decoder(json);
      } catch (_) {
        object = null;
      }
    }

    String? authorizationState;
    if (isAuthorization) {
      final state = json['authorization_state'];
      if (state is Map) authorizationState = state['@type'] as String?;
    }
    return TdEvent(
      type: type,
      clientId: rawClientId is int ? rawClientId : 0,
      extra: extra,
      authorizationState: authorizationState,
      json: raw || (typed && object == null) ? json : null,
      object: object,
    );
  }

  /// The TDLib type, e.g. `updateNewMessage` or `user`.
  final String type;

  /// The client that sent the event.
  final int clientId;

  /// The request this event answers; null for updates.
  final int? extra;

  /// For `updateAuthorizationState`, the new state's type, e.g.
  /// `authorizationStateReady`.
  final String? authorizationState;

  /// The event as JSON, when the demand asked for it.
  final TdJson? json;

  /// The event as a typed object, when the demand asked for it.
  final TdObject? object;

  /// Whether this is an update (its type starts with `update`).
  bool get isUpdate => type.startsWith('update');
}
