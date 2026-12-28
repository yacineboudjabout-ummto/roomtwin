import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/data/project_repository.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';

import '../support/app.dart';
import '../support/engine.dart';
import '../support/rooms.dart';

void main() {
  setUpAll(initEngineForTest);

  testWidgets('each room shows its plan and its size', (tester) async {
    await pumpApp(
      tester,
      fill: (db) async {
        final repository = ProjectRepository(db);
        await repository.create(
          name: 'Office',
          room: drawRectangle(width: 4, depth: 3, ceilingHeight: 2.5),
        );
        await repository.create(
          name: 'Hall',
          room: drawRectangle(width: 2, depth: 3, ceilingHeight: 2.5),
        );
      },
    );
    expect(find.byType(PlanDrawing), findsNWidgets(2));
    expect(find.text('12 m²'), findsOneWidget);
    expect(find.text('6 m²'), findsOneWidget);
  });

  testWidgets('a room that makes no sense does not break the list', (
    tester,
  ) async {
    await pumpApp(
      tester,
      fill: (db) => ProjectRepository(db).create(name: 'Odd', room: flatRoom()),
    );
    expect(find.text('Odd'), findsOneWidget);
    expect(find.byType(PlanDrawing), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
