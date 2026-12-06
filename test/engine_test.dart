// Tests for Tdlib and TdClient against a fake transport. No native TDLib
// needed.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdlib/tdlib.dart';

/// Records requests and replays the JSON a test pushes, as a transport would.
final class FakeTransport extends TdTransport {
  final List<(int, Map<String, dynamic>)> sent = [];
  late void Function(List<TdEvent>) _onEvents;
  int _nextClientId = 1;

  @override
  Future<void> start(
    void Function(List<TdEvent>) onEvents,
    void Function(Object) onError,
  ) async => _onEvents = onEvents;

  @override
  int createClientId() => _nextClientId++;

  @override
  void send(int clientId, String request) {
    final json = jsonDecode(request) as Map<String, dynamic>;
    sent.add((clientId, json));
    if (json['@type'] == 'close') {
      scheduleMicrotask(
        () => push(clientId, {
          '@type': 'updateAuthorizationState',
          'authorization_state': {'@type': 'authorizationStateClosed'},
        }),
      );
    }
  }

  @override
  String? execute(String request) =>
      jsonEncode({'@type': 'optionValueString', 'value': tdlibVersion});

  @override
  Future<void> close() async {}

  /// Delivers [json] from client [clientId].
  void push(int clientId, Map<String, dynamic> json) {
    final event = TdEvent.fromJson({...json, '@client_id': clientId}, demand);
    if (event != null) _onEvents([event]);
  }

  /// The `@extra` of the last request of type [type].
  int extraOf(String type) =>
      sent.lastWhere((s) => s.$2['@type'] == type).$2['@extra'] as int;
}

void main() {
  late FakeTransport transport;
  late Tdlib tdlib;
  late TdClient client;

  setUp(() async {
    transport = FakeTransport();
    tdlib = await Tdlib.start(transport: transport);
    client = tdlib.createClient();
  });

  tearDown(() => tdlib.close());

  test('invoke completes with the typed reply', () async {
    final version = client.invoke(const GetOption(name: 'version'));
    final extra = transport.extraOf('getOption');
    expect(extra.isEven, isTrue);
    transport.push(client.id, {
      '@type': 'optionValueString',
      '@extra': extra,
      'value': '1.8.71',
    });
    expect(await version, isA<OptionValueString>());
  });

  test('api methods send the same request', () async {
    final version = client.api.getOption(name: 'version');
    transport.push(client.id, {
      '@type': 'optionValueString',
      '@extra': transport.extraOf('getOption'),
      'value': '1.8.71',
    });
    expect((await version as OptionValueString).value, '1.8.71');
  });

  test('a reply that fails to decode fails only its request', () async {
    final me = client.invoke(const GetMe());
    transport.push(client.id, {
      '@type': 'user',
      '@extra': transport.extraOf('getMe'),
    });
    await expectLater(me, throwsA(isA<TypeError>()));
  });

  test('an error reply throws TdException', () async {
    final me = client.invoke(const GetMe());
    transport.push(client.id, {
      '@type': 'error',
      '@extra': transport.extraOf('getMe'),
      'code': 400,
      'message': 'BAD',
    });
    await expectLater(
      me,
      throwsA(isA<TdException>().having((e) => e.code, 'code', 400)),
    );
  });

  test('a reply nobody waits for never reaches the updates', () async {
    final updates = <Update>[];
    client.updates.listen(updates.add);
    transport.push(client.id, {'@type': 'ok', '@extra': 998});
    transport.push(client.id, {'@type': 'ok', '@extra': 999});
    await pumpEventQueue();
    expect(updates, isEmpty);
  });

  test("another client's reply doesn't complete a request", () async {
    final other = tdlib.createClient();
    var done = false;
    client.invoke(const SetOption(name: 'x')).then((_) => done = true);
    final extra = transport.extraOf('setOption');
    transport.push(other.id, {'@type': 'ok', '@extra': extra});
    await pumpEventQueue();
    expect(done, isFalse);
    transport.push(client.id, {'@type': 'ok', '@extra': extra});
    await pumpEventQueue();
    expect(done, isTrue);
  });

  test('send adds no @extra', () {
    client.send(const SetOption(name: 'online'));
    final request = transport.sent.last.$2;
    expect(request['@type'], 'setOption');
    expect(request.containsKey('@extra'), isFalse);
  });

  test('raw invoke returns the JSON reply, errors included', () async {
    final reply = client.raw.invoke({'@type': 'getOption', 'name': 'x'});
    final extra = transport.extraOf('getOption');
    expect(extra.isOdd, isTrue);
    transport.push(client.id, {'@type': 'error', '@extra': extra, 'code': 1});
    expect((await reply).type, 'error');
    expect(
      () => client.raw.invoke({'@type': 'getMe', '@extra': 1}),
      throwsArgumentError,
    );
  });

  test('updates arrive typed and raw, in order', () async {
    final typed = <Update>[];
    final raw = <String?>[];
    client.on<UpdateChatTitle>().listen(typed.add);
    client.raw.updates.listen((u) => raw.add(u.type));
    transport.push(client.id, {
      '@type': 'updateChatTitle',
      'chat_id': 7,
      'title': 'a',
    });
    transport.push(client.id, {'@type': 'updateSomethingNewer'});
    await pumpEventQueue();
    expect(typed.single, isA<UpdateChatTitle>());
    expect(raw, ['updateChatTitle', 'updateSomethingNewer']);
  });

  test('an update of an unknown type is an UndecodedUpdate', () async {
    final updates = <Update>[];
    client.updates.listen(updates.add);
    transport.push(client.id, {'@type': 'updateSomethingNewer'});
    await pumpEventQueue();
    expect(updates.single, isA<UndecodedUpdate>());
  });

  test('authorizationStates replays the current state', () async {
    transport.push(client.id, {
      '@type': 'updateAuthorizationState',
      'authorization_state': {'@type': 'authorizationStateWaitPhoneNumber'},
    });
    final first = await client.authorizationStates.first;
    expect(first, isA<AuthorizationStateWaitPhoneNumber>());
  });

  test('closing fails pending requests and ends the streams', () async {
    final me = client.invoke(const GetMe());
    final updatesDone = client.updates.drain<void>();
    await client.close();
    await expectLater(me, throwsA(isA<TdClientClosedException>()));
    await updatesDone;
    expect(client.isClosed, isTrue);
    expect(tdlib.clients, isEmpty);
  });

  test('coalesce keeps the newest event per key, in order', () async {
    final out = await Stream.fromIterable([
      (1, 'a'),
      (2, 'b'),
      (1, 'c'),
      (3, 'd'),
    ]).coalesce((e) => e.$1).toList();
    expect(out, [(2, 'b'), (1, 'c'), (3, 'd')]);
  });
}
