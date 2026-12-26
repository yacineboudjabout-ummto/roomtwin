import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/features/layouts/layout_texts.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_ar.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_en.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations_fr.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';
import 'package:roomtwin_core/src/widgets/measure_text.dart';

import '../support/engine.dart';
import '../support/rooms.dart';

EngineChange change(
  EngineAspect aspect,
  double before,
  double after,
  double points,
) => EngineChange(aspect: aspect, before: before, after: after, points: points);

const desk = Item(
  catalogId: 'desk',
  size: ItemSize(width: 1.4, depth: 0.7, height: 0.74),
  x: 1,
  z: 1,
);

void main() {
  setUpAll(initEngineForTest);

  final english = MeasureFormat(AppLocalizationsEn(), LengthUnit.centimetres);
  final room = rectangularRoom();

  List<String> tell(
    List<EngineChange> changes, {
    MeasureFormat? format,
    Item to = desk,
    EngineSpot spot = EngineSpot.window,
  }) => [
    for (final reason in reasons(
      format ?? english,
      Design(room: room, items: const [desk]),
      items: [to],
      changes: changes,
      spots: [spot],
    ))
      '${reason.isBetter ? '+' : '-'} ${reason.text}',
  ];

  test('a desk that moved is named with its new place, once', () {
    final moved = desk.copyWith(x: 3);
    expect(
      tell(to: moved, [
        change(EngineAspect.glare, 183, 2, 25),
        change(EngineAspect.chairSpace, 0.6, 1.2, 20),
        change(EngineAspect.openFloor, 0.41, 0.2, -10),
      ]),
      [
        '+ Desk next to a window: glare drops from 3 h to 0 min a day',
        '+ The space for the chair grows from 60 cm to 120 cm',
        '- The open floor shrinks from 40% to 20%',
      ],
    );
  });

  test('a desk that stayed is not said to have moved', () {
    expect(tell([change(EngineAspect.daylight, 0.2, 0.6, 20)]), [
      '+ The desk gets more daylight',
    ]);
  });

  test('numbers are no finer than they are known', () {
    // The ways are measured in squares of 10 cm.
    expect(tell([change(EngineAspect.walkway, 0.583, 0.922, 40)]), [
      '+ The narrowest way widens from 60 cm to 90 cm',
    ]);
    final inches = MeasureFormat(AppLocalizationsEn(), LengthUnit.inches);
    expect(
      tell(format: inches, [change(EngineAspect.walkway, 0.58, 0.92, 9)]),
      ['+ The narrowest way widens from 23 in to 36 in'],
    );
  });

  test('a change that rounding hides is left out', () {
    expect(
      tell([
        change(EngineAspect.walkway, 0.60, 0.61, 4),
        change(EngineAspect.glare, 31, 28, 3),
        change(EngineAspect.openFloor, 0.21, 0.19, -3),
      ]),
      isEmpty,
    );
  });

  test('no way at all is a problem of its own, not a width', () {
    expect(tell([change(EngineAspect.walkway, 0, 0.9, 50)]), isEmpty);
    expect(tell([change(EngineAspect.walkway, 0.9, 0, -50)]), isEmpty);
  });

  test('glare is told in hours and minutes', () {
    String of(double minutes) =>
        tell([change(EngineAspect.glare, minutes, 0, 9)]).single;
    expect(of(45), contains('from 45 min to 0 min'));
    expect(of(95), contains('from 1 h 30 min to'));
  });

  test('French and Arabic make whole sentences', () {
    final moved = desk.copyWith(x: 3);
    final changes = [
      change(EngineAspect.glare, 180, 60, 20),
      change(EngineAspect.view, 0.2, 0.9, 14),
    ];
    final french = MeasureFormat(AppLocalizationsFr(), LengthUnit.centimetres);
    expect(tell(format: french, to: moved, changes), [
      '+ Bureau près d’une fenêtre : les reflets passent de 3 h à 1 h par jour',
      '+ Depuis la porte, la vue porte plus loin',
    ]);
    final arabic = MeasureFormat(AppLocalizationsAr(), LengthUnit.centimetres);
    expect(
      tell(format: arabic, to: moved, changes).first,
      contains('من 3 ساعات إلى ساعة'),
    );
  });
}
