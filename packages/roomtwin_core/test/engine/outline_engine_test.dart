import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/generated/api/failure.dart';
import 'package:roomtwin_core/src/engine/generated/api/outline.dart';

import '../support/engine.dart';

void main() {
  setUpAll(initEngineForTest);

  const rectangle = [
    FloorPoint(x: 0, z: 0),
    FloorPoint(x: 4.2, z: 0),
    FloorPoint(x: 4.2, z: 3.1),
    FloorPoint(x: 0, z: 3.1),
  ];

  test('Dart gets area and wall lengths measured by Rust', () {
    final report = measureOutline(
      corners: rectangle,
      cornerUncertaintyM: 0,
      scaleUncertainty: 0.03,
      typedWalls: Uint32List(0),
      guessedWalls: Uint32List(0),
    );

    expect(report.area.value, closeTo(13.02, 1e-9));
    expect(report.area.uncertainty, closeTo(0.7812, 1e-9));
    expect(report.walls.map((w) => w.value), [4.2, 3.1, 4.2, 3.1]);
  });

  test('a Rust error reaches Dart as a typed exception', () {
    expect(
      () => measureOutline(
        corners: rectangle.take(2).toList(),
        cornerUncertaintyM: 0,
        scaleUncertainty: 0,
        typedWalls: Uint32List(0),
        guessedWalls: Uint32List(0),
      ),
      throwsA(
        isA<EngineFailure>()
            .having((f) => f.problem, 'problem', EngineProblem.tooFewCorners)
            .having((f) => f.detail, 'detail', contains('got 2')),
      ),
    );
  });
}
