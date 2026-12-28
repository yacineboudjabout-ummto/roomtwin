import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/room.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/fake_outlet.dart';
import '../support/fake_renderer.dart';
import '../support/fonts.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(() async {
    await initEngineForTest();
    await loadAppFont();
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> openRoom(
    WidgetTester tester,
    FakeOutlet outlet, {
    Room? room,
    FakeRenderer? renderer,
  }) async {
    final shape = room ?? rectangularRoom();
    await pumpApp(
      tester,
      outlet: outlet,
      createRenderer: renderer == null ? null : () async => renderer,
      fill: (db) async {
        final repository = ProjectRepository(db);
        final id = await repository.create(name: 'Office', room: shape);
        await repository.saveDesign(id, Design(room: shape, items: messyItems));
      },
    );
    await tapText(tester, 'Office');
  }

  Future<void> openExport(WidgetTester tester) async {
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Save or share');
  }

  /// Files are made in real time.
  Future<void> press(WidgetTester tester, String button, Finder result) async {
    await tester.ensureVisible(find.text(button));
    await tester.pumpAndSettle();
    await tester.tap(find.text(button));
    await tester.pump();
    await pumpUntil(tester, result);
  }

  testWidgets('a room is saved as PDF, picture and 3D model', (tester) async {
    final outlet = FakeOutlet();
    await openRoom(tester, outlet);
    await openExport(tester);
    expect(find.textContaining('at a scale of 1:30'), findsOneWidget);

    await press(tester, 'Save to phone', find.text('Saved: Office.pdf'));
    await tapText(tester, 'Picture');
    expect(find.textContaining('Saved'), findsNothing);
    await press(tester, 'Save to phone', find.text('Saved: Office.png'));
    await tapText(tester, '3D model');
    await press(tester, 'Save to phone', find.text('Saved: Office.glb'));

    expect(outlet.saved.map((f) => f.mimeType), [
      'application/pdf',
      'image/png',
      'model/gltf-binary',
    ]);
    String start(int file) =>
        latin1.decode(outlet.saved[file].bytes.sublist(0, 8));
    expect(start(0), '%PDF-1.7');
    expect(start(1), contains('PNG'));
    expect(start(2), startsWith('glTF'));
    // The name of the furniture in the user's language.
    expect(latin1.decode(outlet.saved[2].bytes), contains('Double bed'));
  });

  testWidgets('sharing hands over the same file', (tester) async {
    final outlet = FakeOutlet();
    await openRoom(tester, outlet);
    await openExport(tester);
    await tester.ensureVisible(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(find.text('Making the file'), findsOneWidget);
    for (var i = 0; i < 250 && outlet.shared.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(outlet.shared.single.name, 'Office.pdf');
    expect(find.text('Making the file'), findsNothing);
  });

  testWidgets('changing your mind is no error and no success', (tester) async {
    final outlet = FakeOutlet()..isCancelled = true;
    await openRoom(tester, outlet);
    await openExport(tester);
    await tapText(tester, '3D model');
    await tester.tap(find.text('Save to phone'));
    await tester.pump();
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
      if (find.text('Making the file').evaluate().isEmpty) break;
    }
    expect(find.textContaining('Saved'), findsNothing);
    expect(find.textContaining('could not'), findsNothing);
  });

  testWidgets('a full phone is told in words', (tester) async {
    final outlet = FakeOutlet()..isBroken = true;
    await openRoom(tester, outlet);
    await openExport(tester);
    await tapText(tester, '3D model');
    await press(
      tester,
      'Save to phone',
      find.textContaining('could not be made or saved'),
    );
    expect(tester.takeException(), isA<Exception>());
    // And it can be tried again.
    outlet.isBroken = false;
    await press(tester, 'Save to phone', find.text('Saved: Office.glb'));
  });

  testWidgets('the 3D view is saved as it is shown', (tester) async {
    final outlet = FakeOutlet();
    final renderer = FakeRenderer();
    await openRoom(tester, outlet, renderer: renderer);
    await tapText(tester, '3D');
    await tester.ensureVisible(find.text('Save this view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save this view'));
    await pumpUntil(tester, find.byType(RawImage));
    await press(tester, 'Save to phone', find.text('Saved: Office.png'));
    expect(outlet.saved.single.mimeType, 'image/png');
  });

  testWidgets('a 3D view that gives no picture says so', (tester) async {
    final renderer = FakeRenderer()..isBroken = true;
    await openRoom(tester, FakeOutlet(), renderer: renderer);
    await tapText(tester, '3D');
    await tapText(tester, 'Save this view');
    expect(tester.takeException(), isA<Exception>());
    expect(find.textContaining('could not be made or saved'), findsOneWidget);
  });
}
