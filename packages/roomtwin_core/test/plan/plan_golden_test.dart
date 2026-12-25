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
import 'package:roomtwin_core/src/engine/room_engine.dart';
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

  Future<void> show(
    WidgetTester tester,
    Room room, {
    required RoomTwinTokens tokens,
    String language = 'en',
    PlanTarget? selected,
  }) async {
    tester.view
      ..physicalSize = const Size(720, 840)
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
          home: Scaffold(
            body: PlanDrawing(room: room, selected: selected),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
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
}
