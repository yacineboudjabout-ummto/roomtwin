@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/app.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/data/providers.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/furniture/catalog.dart';
import 'package:roomtwin_core/src/furniture/item_thumbnail.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_target.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';
import 'package:roomtwin_core/src/theme/app_theme.dart';
import 'package:roomtwin_core/src/theme/tokens.dart';

import '../support/engine.dart';

Opening _opening(
  OpeningKind kind,
  int wall,
  double offset,
  double width, {
  HingeSide? hinge,
  DoorSwing? swing,
}) => Opening(
  kind: kind,
  wallIndex: wall,
  offset: offset,
  width: width,
  height: 1.2,
  sillHeight: kind == OpeningKind.window ? 0.9 : 0,
  hinge: hinge,
  swing: swing,
);

/// Every kind of opening, and doors that open every way.
final _room =
    drawLShape(
      width: 5,
      depth: 5,
      cutWidth: 2,
      cutDepth: 1.8,
      ceilingHeight: 2.5,
    ).copyWith(
      openings: [
        _opening(OpeningKind.window, 0, 1.5, 1.6),
        _opening(
          OpeningKind.door,
          1,
          0.4,
          0.9,
          hinge: HingeSide.left,
          swing: DoorSwing.inward,
        ),
        _opening(
          OpeningKind.door,
          1,
          1.8,
          0.8,
          hinge: HingeSide.right,
          swing: DoorSwing.outward,
        ),
        _opening(
          OpeningKind.door,
          5,
          0.5,
          0.9,
          hinge: HingeSide.right,
          swing: DoorSwing.inward,
        ),
        _opening(OpeningKind.passage, 4, 1, 1.2),
      ],
    );

void main() {
  setUpAll(() async {
    await initEngineForTest();
    final font = FontLoader('packages/roomtwin_core/Cairo')
      ..addFont(
        File('assets/fonts/Cairo.ttf').readAsBytes().then(ByteData.sublistView),
      );
    await font.load();
  });

  Future<void> showWidget(
    WidgetTester tester,
    Widget child, {
    required RoomTwinTokens tokens,
    String language = 'en',
    Size size = const Size(720, 840),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesProvider.overrideWith(
            (ref) => Stream.value(const Preferences()),
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: roomTwinLocalizations,
          theme: roomTwinTheme(tokens, Brightness.light),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> show(
    WidgetTester tester,
    Room room, {
    required RoomTwinTokens tokens,
    String language = 'en',
    PlanTarget? selected,
    List<Item> items = const [],
  }) {
    final design = Design(room: room, items: items);
    return showWidget(
      tester,
      PlanDrawing(
        room: room,
        items: items,
        fits: [for (var i = 0; i < items.length; i++) checkFit(design, i)],
        selected: selected,
      ),
      tokens: tokens,
      language: language,
    );
  }

  testWidgets('light, with every kind of opening', (tester) async {
    await show(tester, _room, tokens: RoomTwinTokens.light);
    await expectLater(
      find.byType(PlanDrawing),
      matchesGoldenFile('goldens/plan_light.png'),
    );
  });

  testWidgets('dark, in Arabic, with a selected wall', (tester) async {
    await show(
      tester,
      _room,
      tokens: RoomTwinTokens.dark,
      language: 'ar',
      selected: const WallTarget(0),
    );
    await expectLater(
      find.byType(PlanDrawing),
      matchesGoldenFile('goldens/plan_dark_ar.png'),
    );
  });

  testWidgets('walls that are not square', (tester) async {
    final slanted = moveCorner(
      drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5),
      2,
      const Corner(3, 3.8),
    );
    await show(
      tester,
      slanted,
      tokens: RoomTwinTokens.light,
      selected: const CornerTarget(2),
    );
    await expectLater(
      find.byType(PlanDrawing),
      matchesGoldenFile('goldens/plan_slanted.png'),
    );
  });

  Item placed(String id, double x, double z, {double y = 0, double turn = 0}) =>
      entryOf(id)!.toItem().copyWith(x: x, y: y, z: z, rotation: turn);

  testWidgets('a furnished room, with a desk in a tight space', (tester) async {
    await show(
      tester,
      drawRectangle(width: 4.2, depth: 4, ceilingHeight: 2.5).copyWith(
        openings: [
          _opening(OpeningKind.window, 0, 1.8, 1.6),
          _opening(
            OpeningKind.door,
            2,
            2.9,
            0.9,
            hinge: HingeSide.left,
            swing: DoorSwing.inward,
          ),
        ],
      ),
      tokens: RoomTwinTokens.light,
      selected: const ItemTarget(0),
      items: [
        placed('desk', 2.25, 0.35),
        placed('wardrobe', 0.75, 0.3),
        placed('drawers', 3.2, 0.25),
        placed('monitor-27', 2.25, 0.25, y: 0.74),
        placed('chair-office', 2.25, 1.05, turn: 3.14159),
        placed('bed-double', 3.17, 2.6, turn: -1.5708),
        placed('rug', 1.5, 2.2),
        placed('table-round', 0.7, 1.9),
        placed('plant-floor', 3.9, 0.8),
      ],
    );
    await expectLater(
      find.byType(PlanDrawing),
      matchesGoldenFile('goldens/plan_furnished.png'),
    );
  });

  testWidgets('a conflict, in dark and Arabic', (tester) async {
    await show(
      tester,
      drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5),
      tokens: RoomTwinTokens.dark,
      language: 'ar',
      selected: const ItemTarget(1),
      items: [
        placed('sofa-3', 1.4, 0.475),
        placed('desk-corner-left', 2.6, 0.9),
        placed('table-coffee', 1.2, 2.0, turn: 0.5),
      ],
    );
    await expectLater(
      find.byType(PlanDrawing),
      matchesGoldenFile('goldens/plan_conflict_dark.png'),
    );
  });

  for (final (name, tokens) in [
    ('light', RoomTwinTokens.light),
    ('dark', RoomTwinTokens.dark),
  ]) {
    testWidgets('every catalog item, $name', (tester) async {
      await showWidget(
        tester,
        ColoredBox(
          color: tokens.sheet,
          child: GridView.count(
            crossAxisCount: 9,
            padding: const EdgeInsets.all(8),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            children: [
              for (final entry in catalog) ItemThumbnail(entry.toItem()),
            ],
          ),
        ),
        tokens: tokens,
        size: const Size(1800, 840),
      );
      await expectLater(
        find.byType(GridView),
        matchesGoldenFile('goldens/catalog_$name.png'),
      );
    });
  }
}
