// ignore_for_file: implementation_imports
import 'dart:developer' show Timeline;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:roomtwin/export/phone_files.dart';
import 'package:roomtwin/light/phone_compass.dart';
import 'package:roomtwin/rendering/thermion_scene_renderer.dart';
import 'package:roomtwin/scanning/arcore_room_scanner.dart';
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:roomtwin_core/src/data/providers.dart';
import 'package:roomtwin_core/src/engine/furniture_engine.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/engine/room_engine.dart';
import 'package:roomtwin_core/src/features/export/plan_sheet.dart';
import 'package:roomtwin_core/src/features/export/room_files.dart';
import 'package:roomtwin_core/src/furniture/catalog.dart';
import 'package:roomtwin_core/src/l10n/generated/app_localizations.dart';
import 'package:roomtwin_core/src/model/design.dart';
import 'package:roomtwin_core/src/model/room.dart';
import 'package:roomtwin_core/src/plan/plan_view.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';
import 'package:roomtwin_core/src/widgets/measure_text.dart';
import 'package:thermion_flutter/thermion_flutter.dart' hide View;

/// Measures the targets of section 11 of the specification on a real phone.
///
/// Build it so that it installs beside the app and never sees its rooms:
/// `flutter build apk --profile --target-platform android-arm64
/// --target integration_test/speed_test.dart --android-project-arg=speedTest=1`
///
/// It runs by itself for about a minute, then shows its results. They are also
/// in the log, on lines that start with SPEED.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // Frames come as fast as the phone can, as for a user.
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final results = <String>[];
  void report(String line) {
    results.add(line);
    debugPrint('SPEED $line');
  }

  testWidgets('speed', (tester) async {
    final renderers = <_TimedRenderer>[];
    await startRoomTwin(
      createRenderer: () async {
        final renderer = _TimedRenderer(await ThermionSceneRenderer.create());
        renderers.add(renderer);
        return renderer;
      },
      scanner: ArCoreRoomScanner(),
      compass: PhoneCompass(),
      outlet: PhoneFiles(),
    );
    await _waitFor(tester, find.byType(Scrollable));
    final screen = tester.view;
    report(
      'screen ${screen.physicalSize.width.round()}x'
      '${screen.physicalSize.height.round()} at '
      '${screen.display.refreshRate.round()} Hz',
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RoomTwinApp)),
    );
    final design = _furnished(15);
    final repository = container.read(projectRepositoryProvider);
    final name = 'Speed ${DateTime.now().millisecondsSinceEpoch}';
    final id = await repository.create(name: name, room: design.room);
    await repository.saveDesign(id, design);
    await _waitFor(tester, find.text(name));

    // Until this has finished, a crash can lose the last edit.
    final saves = <double>[];
    for (var i = 0; i < 20; i++) {
      final watch = Stopwatch()..start();
      await repository.saveDesign(id, design);
      saves.add(watch.elapsedMicroseconds / 1000);
    }
    report('save an edit with 15 items: ${_spread(saves)} ms');

    // Opening a saved room, three times.
    final opened = <int>[];
    for (var i = 0; i < 3; i++) {
      final watch = Stopwatch()..start();
      await tester.tap(find.text(name));
      while (find.byType(PlanView).evaluate().isEmpty) {
        await tester.pump();
      }
      await tester.pump();
      opened.add(watch.elapsedMilliseconds);
      await tester.pumpAndSettle();
      if (i < 2) {
        await tester.pageBack();
        await _waitFor(tester, find.text(name));
      }
    }
    report('open a room with 15 items: $opened ms (target 2000)');

    // Dragging a desk over the plan.
    final plan = tester.state<PlanViewState>(find.byType(PlanView));
    final desk = design.items.first;
    final start =
        tester.getTopLeft(find.byType(PlanView)) +
        plan.viewport.toScreen(Corner(desk.x, desk.z));
    report(
      'drag on the plan: ${await _flutterFrames(() async {
        final finger = await tester.startGesture(start);
        final end = Stopwatch()..start();
        while (end.elapsedMilliseconds < 4000) {
          final t = end.elapsedMilliseconds / 1000 * math.pi;
          await finger.moveTo(start + Offset(60 * math.sin(t), 40 * math.sin(t * 1.7)));
          await tester.pump();
        }
        await finger.up();
      })}',
    );
    await tester.pumpAndSettle();

    // The 3D view, from the first tap to the first finished picture.
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    final waited = Stopwatch()..start();
    await tester.tap(find.text('3D'));
    while (waited.elapsedMilliseconds < 20000) {
      await tester.pump();
      if (renderers.isEmpty || renderers.last.lightSent == 0) continue;
      final frames = await FilamentApp.instance!.getFrameInfoHistory(count: 4);
      if (frames.any(
        (f) =>
            f.gpuFrameCompleteInNanos != null &&
            (f.beginFrameInNanos ?? 0) > renderers.last.lightSent,
      )) {
        break;
      }
    }
    report('open 3D the first time: ${waited.elapsedMilliseconds} ms');
    await _pumpFor(tester, const Duration(seconds: 1));

    final view = tester.getRect(find.byType(ThermionWidget));
    Future<void> walk(int milliseconds) async {
      // On the floor beside the furniture nothing is selected, so this walks.
      final from = view.topLeft + const Offset(24, 24);
      final end = Stopwatch()..start();
      while (end.elapsedMilliseconds < milliseconds) {
        final finger = await tester.startGesture(from);
        for (var i = 0; i < 40; i++) {
          await finger.moveBy(const Offset(4, 0));
          await tester.pump();
        }
        await finger.up();
      }
    }

    report('3D by day: ${await _sceneFrames(tester, () => walk(6000))}');
    // Lamps cost the most.
    await tester.ensureVisible(find.text('Evening'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evening'));
    await _pumpFor(tester, const Duration(milliseconds: 500));
    report(
      '3D in the evening with lamps: '
      '${await _sceneFrames(tester, () => walk(6000))}',
    );
    report('3D quality after that: ${renderers.last.quality.name}');

    // From moving the slider to the picture that shows it.
    final slider = find.byType(Slider);
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    final answers = <double>[];
    for (var i = 0; i < 30; i++) {
      final widget = tester.widget<Slider>(slider);
      final sent = renderers.last.lightSent;
      final from = Timeline.now * 1000;
      widget.onChanged!(widget.min + (widget.max - widget.min) * (i + 5) / 40);
      final limit = Stopwatch()..start();
      while (limit.elapsedMilliseconds < 1000) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
        if (renderers.last.lightSent == sent) continue;
        final frames = await FilamentApp.instance!.getFrameInfoHistory(
          count: 8,
        );
        final shown =
            frames
                .where(
                  (f) => (f.beginFrameInNanos ?? 0) > renderers.last.lightSent,
                )
                .map((f) => f.gpuFrameCompleteInNanos)
                .nonNulls
                .toList()
              ..sort();
        if (shown.isEmpty) continue;
        answers.add((shown.first - from) / 1e6);
        break;
      }
      await tester.pump(const Duration(milliseconds: 50));
    }
    report(
      'time slider: ${_spread(answers)} ms, ${answers.length} of 30 answered '
      '(target 50)',
    );
    await tester.pageBack();
    await _waitFor(tester, find.text(name));

    // Work that has no frame rate.
    final ten = _furnished(10);
    final searches = <int>[];
    for (var seed = 1; seed <= 3; seed++) {
      final watch = Stopwatch()..start();
      await findLayouts(ten, seed: seed).run();
      searches.add(watch.elapsedMilliseconds);
    }
    report('three layouts for 10 items: $searches ms (target 3000)');

    final sheet = PlanSheet(
      design: design,
      name: 'Speed',
      date: 'today',
      format: MeasureFormat(
        lookupAppLocalizations(const ui.Locale('en')),
        LengthUnit.centimetres,
      ),
      direction: TextDirection.ltr,
    );
    for (final kind in ExportKind.values) {
      final watch = Stopwatch()..start();
      final file = await makeRoomFile(sheet, kind);
      report(
        'make ${kind.name}: ${watch.elapsedMilliseconds} ms, '
        '${file.bytes.length ~/ 1024} kB',
      );
    }
    await repository.delete(id);

    // Stays up for whoever has no cable.
    debugPrint('SPEED finished');
    await tester.pumpWidget(_Results(results));
    await tester.pump();
    await Future<void>.delayed(
      const Duration(
        minutes: int.fromEnvironment('SHOW_MINUTES', defaultValue: 30),
      ),
    );
  }, timeout: const Timeout(Duration(minutes: 40)));
}

/// A bedroom of 5 by 4 m in Algiers with [count] things in it.
Design _furnished(int count) {
  final room = drawRectangle(width: 5, depth: 4, ceilingHeight: 2.5).copyWith(
    heading: 0.5,
    place: (latitude: 36.75, longitude: 3.06, cityId: 'algiers'),
    openings: [
      Opening(
        kind: OpeningKind.window,
        wallIndex: 0,
        offset: 1.5,
        width: 1.6,
        height: 1.2,
        sillHeight: 0.9,
      ),
      Opening(
        kind: OpeningKind.door,
        wallIndex: 2,
        offset: 0.3,
        width: 0.9,
        height: 2.05,
        sillHeight: 0,
        hinge: HingeSide.left,
        swing: DoorSwing.inward,
      ),
    ],
  );
  var design = Design(room: room);
  for (final id in const [
    'desk',
    'monitor-27',
    'chair-office',
    'bed-double',
    'wardrobe',
    'lamp-floor',
    'bookcase',
    'lamp-desk',
    'drawers',
    'plant-floor',
    'pc-tower',
    'speaker',
    'plant-small',
    'stool',
    'laptop',
  ].take(count)) {
    design = addItem(design, entryOf(id)!.toItem()).design;
  }
  expect(design.items, hasLength(count));
  return design;
}

/// What Flutter managed to draw while [action] ran.
Future<String> _flutterFrames(Future<void> Function() action) async {
  final timings = <ui.FrameTiming>[];
  void collect(List<ui.FrameTiming> some) => timings.addAll(some);
  SchedulerBinding.instance.addTimingsCallback(collect);
  await action();
  // The engine reports frames in batches, once a second.
  await Future<void>.delayed(const Duration(milliseconds: 1500));
  SchedulerBinding.instance.removeTimingsCallback(collect);
  final starts = [
    for (final t in timings)
      t.timestampInMicroseconds(ui.FramePhase.vsyncStart) * 1000,
  ];
  final work = [
    for (final t in timings)
      math.max(
            t.buildDuration.inMicroseconds,
            t.rasterDuration.inMicroseconds,
          ) /
          1000,
  ];
  return '${_rate(starts)}; work per frame ${_spread(work)} ms';
}

/// What Filament managed to draw while [action] ran.
Future<String> _sceneFrames(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  final starts = <int, int>{};
  var running = true;
  Future<void> watch() async {
    while (running) {
      for (final f in await FilamentApp.instance!.getFrameInfoHistory(
        count: 16,
      )) {
        if (f.beginFrameInNanos case final start?) starts[f.frameId] = start;
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
  }

  final watching = watch();
  // What was drawn before does not count.
  await Future<void>.delayed(const Duration(milliseconds: 100));
  final first = starts.keys.fold(0, math.max);
  await action();
  running = false;
  await watching;
  starts.removeWhere((id, _) => id <= first);
  return _rate(starts.values.toList());
}

/// Frames a second: overall, and in the slowest second.
String _rate(List<int> starts) {
  if (starts.length < 10) return 'only ${starts.length} frames';
  starts.sort();
  double rate(int from, int to) =>
      (to - from) / ((starts[to] - starts[from]) / 1e9);
  var slowest = double.infinity;
  for (var from = 0, to = 0; to < starts.length; to++) {
    if (starts[to] - starts[from] < 1e9) continue;
    slowest = math.min(slowest, rate(from, to));
    while (starts[to] - starts[from] >= 1e9) {
      from++;
    }
  }
  return '${rate(0, starts.length - 1).toStringAsFixed(1)} fps, slowest second '
      '${slowest.toStringAsFixed(1)} (goal 60, never under 30)';
}

String _spread(List<double> values) {
  if (values.isEmpty) return 'none';
  values.sort();
  String at(double share) =>
      values[((values.length - 1) * share).round()].toStringAsFixed(1);
  return 'middle ${at(0.5)}, 9 of 10 under ${at(0.9)}, worst ${at(1)}';
}

/// Notes when the light of a moment has been handed to the engine.
class _TimedRenderer implements SceneRenderer {
  _TimedRenderer(this._real);

  final SceneRenderer _real;

  /// Nanoseconds on the clock that Filament uses, or 0.
  int lightSent = 0;
  SceneQuality quality = SceneQuality.full;

  @override
  Future<void> setExposure(double lux) async {
    await _real.setExposure(lux);
    lightSent = Timeline.now * 1000;
  }

  @override
  Future<void> setQuality(SceneQuality quality) {
    this.quality = quality;
    return _real.setQuality(quality);
  }

  @override
  Widget buildView() => _real.buildView();

  @override
  Future<SceneObjectId> add(SceneMesh mesh, {Matrix4? transform}) =>
      _real.add(mesh, transform: transform);

  @override
  Future<void> move(SceneObjectId id, Matrix4 transform) =>
      _real.move(id, transform);

  @override
  Future<void> remove(SceneObjectId id) => _real.remove(id);

  @override
  Future<void> setSun(SunLight? sun) => _real.setSun(sun);

  @override
  Future<void> setAmbient(AmbientLight light) => _real.setAmbient(light);

  @override
  Future<void> setLamps(List<LampLight> lamps) => _real.setLamps(lamps);

  @override
  Future<void> setGlow(SceneObjectId id, LinearRgb color, double strength) =>
      _real.setGlow(id, color, strength);

  @override
  Future<ui.Image> capture() => _real.capture();

  @override
  Future<Duration?> frameTime() => _real.frameTime();

  @override
  Future<void> setBackground(Color color) => _real.setBackground(color);

  @override
  Future<void> setActive(bool active) => _real.setActive(active);

  @override
  Future<void> lookAt({required Vector3 from, required Vector3 target}) =>
      _real.lookAt(from: from, target: target);

  @override
  Future<void> dispose() => _real.dispose();
}

class _Results extends StatelessWidget {
  const _Results(this.lines);

  final List<String> lines;

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Finished. Take a screenshot of this page.'),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(line, style: const TextStyle(fontSize: 14)),
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final end = Stopwatch()..start();
  while (end.elapsed < duration) {
    await tester.pump();
  }
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsWidgets);
  await tester.pumpAndSettle();
}
