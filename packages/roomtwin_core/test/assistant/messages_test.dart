import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/assistant/assistant.dart';
import 'package:roomtwin_core/src/assistant/messages.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';

import '../support/engine.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  test('sizes and kinds are sent, and no name, place or position', () {
    final room = rectangularRoom().copyWith(
      heading: 1.25,
      place: (latitude: 36.75, longitude: 3.06, cityId: 'algiers'),
    );
    final items = [
      messyItems[0].copyWith(customName: 'Bed of Lina', locked: true),
      ...messyItems.skip(1),
    ];
    final message = wishMessage(
      '  cozy ',
      design: Design(room: room, items: items),
      spots: [
        EngineSpot.corner,
        for (final _ in items.skip(1)) EngineSpot.wall,
      ],
      language: 'fr',
    );
    expect(message.keys, ['language', 'wish', 'room', 'items']);
    expect(message['wish'], 'cozy');
    expect((message['room']! as Map).keys, [
      'width',
      'depth',
      'windows',
      'doors',
    ]);
    expect((message['items']! as List).first, {
      'kind': 'bed',
      'width': 1.6,
      'depth': 2.0,
      'height': 0.5,
      'spot': 'corner',
      'locked': true,
    });
    final text = jsonEncode(message);
    for (final secret in ['Lina', '36.75', '3.06', 'algiers', '1.25', '3.3']) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('the server knows every kind and every spot', () {
    final server = File('../../server/src/shapes.ts').readAsStringSync();
    Set<String> list(String name) => RegExp('"([A-Za-z]+)"')
        .allMatches(
          RegExp(
            'const $name = \\[(.*?)\\]',
            dotAll: true,
          ).firstMatch(server)![1]!,
        )
        .map((m) => m[1]!)
        .toSet();
    expect(list('kinds'), EngineItemKind.values.map((k) => k.name).toSet());
    expect(list('spots'), EngineSpot.values.map((s) => s.name).toSet());
  });

  Map<String, Object?> answer({
    Object? wishes = const <Object>[],
    Object? light = 1,
    Object? note,
  }) => {
    'weights': {
      'ergonomics': 1,
      'movement': 4,
      'light': light,
      'airflow': 0.25,
      'appearance': 2,
    },
    'wishes': wishes,
    'notPossible': note,
  };

  test('a good answer is read', () {
    final read = readUnderstood(
      answer(
        note: ' No paint. ',
        wishes: [
          {'kind': 'stay', 'item': 0},
          {'kind': 'at', 'item': 1, 'spot': 'window'},
          {'kind': 'not_at', 'item': 1, 'spot': 'corner'},
          {'kind': 'near', 'item': 1, 'other': 0},
          {'kind': 'apart', 'item': 0, 'other': 1},
        ],
      ),
      items: 2,
    );
    expect(read.notPossible, 'No paint.');
    expect(read.wishes.weights.movement, 4);
    expect(read.wishes.weights.airflow, 0.25);
    expect(read.wishes.list, const [
      EngineWish(kind: EngineWishKind.stay, item: 0),
      EngineWish(kind: EngineWishKind.at, item: 1, spot: EngineSpot.window),
      EngineWish(kind: EngineWishKind.notAt, item: 1, spot: EngineSpot.corner),
      EngineWish(kind: EngineWishKind.near, item: 1, partner: 0),
      EngineWish(kind: EngineWishKind.apart, item: 0, partner: 1),
    ]);
    expect(read.changesLayouts, isTrue);
  });

  test('an answer without any change says so', () {
    final same = {
      for (final name in (answer()['weights']! as Map).keys) '$name': 1,
    };
    final nothing = readUnderstood({
      'weights': same,
      'wishes': <Object>[],
    }, items: 2);
    expect(nothing.changesLayouts, isFalse);
    expect(nothing.notPossible, isNull);
    expect(readUnderstood(answer(), items: 2).changesLayouts, isTrue);
  });

  test('nonsense from the server is refused', () {
    for (final wrong in <Object?>[
      null,
      'text',
      <String, Object?>{},
      answer(light: 9),
      answer(light: 0),
      answer(light: double.nan),
      answer(light: '1'),
      answer(wishes: null),
      answer(note: 5),
      answer(note: 'a' * 601),
      answer(
        wishes: [
          for (var i = 0; i < 13; i++) {'kind': 'stay', 'item': 0},
        ],
      ),
      for (final wish in <Object?>[
        'stay',
        {'kind': 'fly', 'item': 0},
        {'kind': 'stay', 'item': 2},
        {'kind': 'stay', 'item': -1},
        {'kind': 'stay', 'item': 0.5},
        {'kind': 'at', 'item': 0, 'spot': 'roof'},
        {'kind': 'at', 'item': 0},
        {'kind': 'near', 'item': 0, 'other': 2},
        {'kind': 'near', 'item': 0},
      ])
        answer(wishes: [wish]),
    ]) {
      expect(
        () => readUnderstood(wrong, items: 2),
        throwsFormatException,
        reason: '$wrong',
      );
    }
  });

  test('friendly words may hold only numbers that were calculated', () {
    const notes = ['Glare drops from 3 hours to 0.', 'Way grows to 1,2 m'];
    String read(String text) => readExplanation({'text': text}, notes: notes);
    expect(read(' Only 0 hours instead of 3! '), startsWith('Only'));
    expect(read('Now 1.2 m wide.'), 'Now 1.2 m wide.');
    expect(read('العرض \u0661\u066b\u0662 م'), isNotEmpty);
    for (final wrong in ['Now 4 hours less.', '12 m', '1.25 m', '', '  ']) {
      expect(() => read(wrong), throwsFormatException, reason: wrong);
    }
    expect(
      () => readExplanation(const <String, Object?>{}, notes: notes),
      throwsFormatException,
    );
  });

  test('only addresses that keep a secret are taken', () {
    for (final (typed, expected) in [
      (' https://room.example/ ', 'https://room.example'),
      ('https://room.example/ai/', 'https://room.example/ai'),
      ('http://localhost:8787', 'http://localhost:8787'),
      ('http://127.0.0.1:8787/', 'http://127.0.0.1:8787'),
    ]) {
      expect('${serverAddress(typed)}', expected);
    }
    for (final wrong in [
      '',
      'room.example',
      'http://room.example',
      'http://192.168.1.5:8787',
      'http://localhost.room.example',
      'https://me:secret@room.example',
      'https://room.example/?a=1',
      'ftp://room.example',
      'https://',
    ]) {
      expect(serverAddress(wrong), isNull, reason: wrong);
    }
  });
}
