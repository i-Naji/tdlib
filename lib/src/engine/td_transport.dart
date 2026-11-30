part of 'engine.dart';

/// How [Tdlib] talks to TDLib. The methods follow TDLib's own
/// `ClientManager`: create a client id, send, receive, execute.
///
/// Built in: `TdFfiTransport` on Android, iOS, macOS, Linux and Windows, and
/// `TdwebTransport` on the web. [Tdlib.start] picks the right one when none
/// is given. Implement this class to reach TDLib some other way, e.g. a
/// TDLib running in another process, or a fake in tests.
abstract class TdTransport {
  /// Starts receiving. Pass every event to [onEvents], in the order TDLib
  /// produced them; turn each JSON object into an event with
  /// [TdEvent.fromJson] and [demand]. Call [onError] when receiving stops
  /// for good.
  Future<void> start(
    void Function(List<TdEvent> events) onEvents,
    void Function(Object error) onError,
  );

  /// TDLib's `td_create_client_id`.
  int createClientId();

  /// TDLib's `td_send`: sends a JSON request to client [clientId].
  void send(int clientId, String request);

  /// TDLib's `td_execute`: runs a JSON request synchronously and returns the
  /// JSON result, or null when this transport can't execute synchronously.
  String? execute(String request) => null;

  /// What the engine currently needs from events.
  TdEventDemand demand = const TdEventDemand();

  /// Called with the new [demand] whenever it changes. Override to forward
  /// it, e.g. to a receive isolate, and call `super`.
  void updateDemand(TdEventDemand demand) => this.demand = demand;

  /// Restarts receiving after [start]'s `onError`, if the transport can.
  Future<void> resume() async {}

  /// Stops receiving and releases the transport.
  Future<void> close();
}
