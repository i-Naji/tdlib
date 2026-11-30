// Tests for the receive worker's helpers and the event demand rules. No
// native TDLib needed.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdlib/src/engine/td_receive_worker.dart';
import 'package:tdlib/tdlib.dart';

void main() {
  Uint8List bytes(Object json) => utf8.encode(jsonEncode(json));

  test('peekType reads @type without decoding', () {
    expect(
      peekType(bytes({'@type': 'updateFile', 'file': <String, Object>{}})),
      'updateFile',
    );
    expect(peekType(bytes({'a': 1, '@type': 'x'})), isNull);
    expect(peekType(Uint8List(0)), isNull);
  });

  group('TdEvent.fromJson', () {
    const typed = TdEventDemand(
      decoder: convertMapToObject,
      typedUpdates: true,
    );

    test('drops an update nobody wants', () {
      expect(
        TdEvent.fromJson({'@type': 'updateNewChat'}, const TdEventDemand()),
        isNull,
      );
    });

    test('keeps a raw reply as JSON and decodes a typed one', () {
      final raw = TdEvent.fromJson({
        '@type': 'ok',
        '@extra': 3,
        '@client_id': 1,
      }, typed)!;
      expect(raw.json, isNotNull);
      expect(raw.object, isNull);
      expect(raw.extra, 3);
      expect(raw.clientId, 1);

      final decoded = TdEvent.fromJson({'@type': 'ok', '@extra': 4}, typed)!;
      expect(decoded.object, isA<Ok>());
      expect(decoded.json, isNull);
    });

    test('always keeps authorization updates as JSON', () {
      final event = TdEvent.fromJson({
        '@type': 'updateAuthorizationState',
        'authorization_state': {'@type': 'authorizationStateReady'},
      }, const TdEventDemand())!;
      expect(event.authorizationState, 'authorizationStateReady');
      expect(event.json, isNotNull);
    });

    test('the update filter drops other types but never authorization', () {
      const filtered = TdEventDemand(
        rawUpdates: true,
        updateTypes: {'updateFile'},
      );
      expect(TdEvent.fromJson({'@type': 'updateNewChat'}, filtered), isNull);
      expect(TdEvent.fromJson({'@type': 'updateFile'}, filtered), isNotNull);
      expect(
        TdEvent.fromJson({'@type': 'updateAuthorizationState'}, filtered),
        isNotNull,
      );
    });
  });
}
