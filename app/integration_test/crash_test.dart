// ignore_for_file: implementation_imports
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin/main.dart' as app;
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:roomtwin_core/src/data/providers.dart';
import 'package:roomtwin_core/src/editor/room_editor.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/item.dart';

/// Does an edit survive when the app is killed soon after it is on screen?
///
/// Start it again and again. Each run first says what the last one left, on a
/// line that starts with CRASH, then moves a box and kills itself. The time in
/// between grows: 0, 10, 25, 50, 100 ms, and again.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('crash', (tester) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(finder, findsWidgets);
      await tester.pumpAndSettle();
    }

    await app.main();
    await waitFor(find.byType(Scrollable));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(RoomTwinApp)),
    );
    final repository = container.read(projectRepositoryProvider);
    final rooms = await repository.watchProjects().first;
    var id = rooms.where((r) => r.name == 'Crash').firstOrNull?.id;
    if (id == null) {
      final room = drawRectangle(width: 9, depth: 3, ceilingHeight: 2.5);
      id = await repository.create(name: 'Crash', room: room);
      await repository.saveDesign(
        id,
        Design(
          room: room,
          items: const [
            Item(
              customName: 'Box',
              size: ItemSize(width: 0.5, depth: 0.5, height: 0.5),
              x: 1,
              z: 1.5,
            ),
          ],
        ),
      );
    }
    final found = (await repository.loadDesign(id))!.items.single.x;
    debugPrint('CRASH found ${found.toStringAsFixed(2)}');

    await waitFor(find.text('Crash'));
    await tester.tap(find.text('Crash'));
    await waitFor(find.text('List'));
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Box'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Box'));
    await waitFor(find.text('Move'));
    await tester.tap(find.text('Move'));
    await waitFor(find.byTooltip('Move right'));
    await tester.tap(find.byTooltip('Move right'));
    // One frame: the new place is on screen now.
    await tester.pump();
    final shown = container
        .read(roomEditorProvider(id))
        .value!
        .design
        .items
        .single
        .x;
    final counter = File('${Directory.systemTemp.path}/crashes');
    final runs = counter.existsSync()
        ? int.parse(counter.readAsStringSync())
        : 0;
    counter.writeAsStringSync('${runs + 1}');
    final wait = const [0, 10, 25, 50, 100][runs % 5];
    debugPrint(
      'CRASH shown ${shown.toStringAsFixed(2)}, killed after $wait ms',
    );
    await Future<void>.delayed(Duration(milliseconds: wait));
    // Nothing gets a chance to finish its work.
    Process.killPid(pid, ProcessSignal.sigkill);
  });
}
