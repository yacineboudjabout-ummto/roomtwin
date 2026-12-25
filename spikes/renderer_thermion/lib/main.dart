// THROWAWAY SPIKE (Phase 0). Not product code: see docs/decisions/0001-renderer.md.
//
// Answers three questions about Thermion/Filament:
//   1. Does a lit, shadow-casting cube render on our Flutter version?
//   2. How long does moving the sun take (time-slider target: under 50 ms)?
//   3. What frame time does a furnished-room-sized scene cost on a real phone?
//   4. Can a wall hidden from the camera still block the sun?
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide View;
import 'package:thermion_flutter/thermion_flutter.dart';
import 'package:vector_math/vector_math_64.dart' as vm;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: SpikePage()),
  );
}

class SpikePage extends StatefulWidget {
  const SpikePage({super.key});

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SpikePageState extends State<SpikePage> {
  ThermionViewer? _viewer;
  ThermionEntity? _sun;
  final List<ThermionAsset> _loadBoxes = [];
  final List<ThermionEntity> _loadLamps = [];
  Timer? _statsTimer;

  double _hour = 15;
  ThermionAsset? _ghostWall;
  bool _loaded = false;
  bool _busy = false;
  bool _movingSun = false;
  String _stats = 'waiting for frames';
  String _slider = 'slider: not moved yet';
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_guard(_setUp));
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    super.dispose();
  }

  /// Shows failures on screen, so the spike cannot fail silently.
  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } catch (error, stack) {
      debugPrint('SPIKE ERROR: $error\n$stack');
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _setUp() async {
    final viewer = await ThermionFlutterPlugin.createViewer();
    await viewer.setBackgroundColor(0.80, 0.83, 0.84, 1);

    // 4 m x 4 m floor and a 60 cm cube resting on it. Units are metres.
    await _box(
      viewer,
      size: vm.Vector3(4, 0.02, 4),
      centre: vm.Vector3(0, -0.01, 0),
      rgb: (0.62, 0.60, 0.55),
    );
    await _box(
      viewer,
      size: vm.Vector3.all(0.6),
      centre: vm.Vector3(0, 0.3, 0),
      rgb: (0.80, 0.27, 0.12),
    );

    _sun = await viewer.addDirectLight(
      DirectLight.sun(
        colorTemperature: 5500,
        intensity: 100000, // lux, clear midday sun
        direction: _sunDirection(_hour),
      ),
    );
    // A weak lamp from the camera side, so shaded faces are not pure black.
    await viewer.addDirectLight(
      DirectLight.point(
        colorTemperature: 6500,
        intensity: 1500000,
        position: vm.Vector3(-2, 2.5, 3),
        falloffRadius: 12,
      ),
    );

    await viewer.setPostProcessing(true);
    await viewer.setShadowsEnabled(true);
    await viewer.setShadowType(ShadowType.PCF);
    await viewer.setAntiAliasing(false, true, false);

    final camera = await viewer.getActiveCamera();
    await camera.lookAt(
      vm.Vector3(1.9, 1.7, 2.6),
      focus: vm.Vector3(0, 0.2, 0),
    );
    await viewer.setRendering(true);

    if (!mounted) return;
    setState(() => _viewer = viewer);
    _statsTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_guard(_readStats)),
    );
  }

  Future<ThermionAsset> _box(
    ThermionViewer viewer, {
    required vm.Vector3 size,
    required vm.Vector3 centre,
    required (double, double, double) rgb,
    bool invisible = false,
  }) async {
    final material = await FilamentApp.instance!.createUbershaderMaterial(
      alphaMode: invisible ? AlphaMode.BLEND : AlphaMode.OPAQUE,
    );
    final alpha = invisible ? 0.0 : 1.0;
    await material.setBaseColorFactor(rgb.$1, rgb.$2, rgb.$3, alpha);
    await material.setMetallicFactor(0);
    await material.setRoughnessFactor(0.8);
    final asset = await viewer.createGeometry(
      CubeGeometry.cube(),
      materialInstances: [material.materialInstance],
    );
    // The helper cube spans -1..1, so half the size is the scale.
    await asset.setTransform(
      vm.Matrix4.compose(centre, vm.Quaternion.identity(), size / 2),
    );
    await asset.setCastShadows(true);
    await asset.setReceiveShadows(!invisible);
    return asset;
  }

  /// Illustrative arc only. Real sun positions come from the engine, Phase 6.
  static vm.Vector3 _sunDirection(double hour) {
    final angle = (hour - 6) / 12 * math.pi;
    return vm.Vector3(
      math.cos(angle),
      -math.max(math.sin(angle), 0.08),
      -0.45,
    ).normalized();
  }

  Future<void> _moveSun(double hour) async {
    setState(() => _hour = hour);
    final viewer = _viewer;
    final sun = _sun;
    if (viewer == null || sun == null || _movingSun) return;
    _movingSun = true;
    try {
      final watch = Stopwatch()..start();
      await viewer.setLightDirection(sun, _sunDirection(hour));
      final ms = watch.elapsedMicroseconds / 1000;
      debugPrint('SPIKE slider call ${ms.toStringAsFixed(2)} ms');
      if (mounted) {
        setState(() => _slider = 'sun update call ${ms.toStringAsFixed(1)} ms');
      }
    } finally {
      _movingSun = false;
    }
  }

  Future<void> _toggleLoad() async {
    final viewer = _viewer;
    if (viewer == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (_loaded) {
        for (final asset in _loadBoxes) {
          await viewer.destroyAsset(asset);
        }
        for (final lamp in _loadLamps) {
          await viewer.removeLight(lamp);
        }
        _loadBoxes.clear();
        _loadLamps.clear();
      } else {
        for (var i = 0; i < 15; i++) {
          final height = 0.15 + (i % 4) * 0.12;
          _loadBoxes.add(
            await _box(
              viewer,
              size: vm.Vector3(0.28, height, 0.28),
              centre: vm.Vector3(
                -1.6 + (i % 5) * 0.8,
                height / 2,
                -1.6 + (i ~/ 5) * 0.55,
              ),
              rgb: (0.25 + i * 0.03, 0.45, 0.50),
            ),
          );
        }
        for (var i = 0; i < 4; i++) {
          _loadLamps.add(
            await viewer.addDirectLight(
              DirectLight.point(
                colorTemperature: 2700,
                intensity: 400000,
                position: vm.Vector3(-1.5 + i, 1, -1),
                falloffRadius: 3,
              ),
            ),
          );
        }
      }
      _loaded = !_loaded;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleGhostWall() async {
    final viewer = _viewer;
    if (viewer == null || _busy) return;
    setState(() => _busy = true);
    try {
      final wall = _ghostWall;
      if (wall != null) {
        await viewer.destroyAsset(wall);
        _ghostWall = null;
      } else {
        _ghostWall = await _box(
          viewer,
          size: vm.Vector3(0.08, 1.2, 1.6),
          centre: vm.Vector3(0.9, 0.6, 0.5),
          rgb: (0, 0, 0),
          invisible: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _readStats() async {
    final frames = await FilamentApp.instance!.getFrameInfoHistory(count: 30);
    final text = describeFrames(frames);
    debugPrint('SPIKE ${_loaded ? 'loaded' : 'cube'}: $text');
    if (mounted) setState(() => _stats = text);
  }

  @override
  Widget build(BuildContext context) {
    final viewer = _viewer;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _error != null
                  ? Center(child: Text('Renderer failed: $_error'))
                  : viewer == null
                  ? const Center(child: Text('Starting renderer'))
                  : ThermionWidget(viewer: viewer),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_stats),
                  Text(_slider),
                  Slider(
                    min: 6,
                    max: 18,
                    value: _hour,
                    onChanged: (h) => unawaited(_guard(() => _moveSun(h))),
                  ),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy
                              ? null
                              : () => unawaited(_guard(_toggleLoad)),
                          child: Text(
                            _loaded ? 'One cube' : '15 boxes, 4 lamps',
                          ),
                        ),
                      ),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => unawaited(_guard(_toggleGhostWall)),
                          child: Text(
                            _ghostWall == null
                                ? 'Add hidden wall'
                                : 'Remove hidden wall',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Summarises real renderer timings. Says "n/a" when the driver reports none.
String describeFrames(List<FrameTimingInfo> frames) {
  String ms(num nanos) => (nanos / 1e6).toStringAsFixed(1);

  final gpu = [
    for (final f in frames)
      if (f.gpuFrameDurationInNanos != null) f.gpuFrameDurationInNanos!,
  ]..sort();
  final begun = [
    for (final f in frames)
      if (f.beginFrameInNanos != null) f,
  ]..sort((a, b) => a.frameId.compareTo(b.frameId));

  var interval = 'n/a';
  if (begun.length > 1) {
    final count = begun.last.frameId - begun.first.frameId;
    final span = begun.last.beginFrameInNanos! - begun.first.beginFrameInNanos!;
    if (count > 0) interval = '${ms(span / count)} ms';
  }
  final gpuText = gpu.isEmpty
      ? 'n/a'
      : 'median ${ms(gpu[gpu.length ~/ 2])} ms, max ${ms(gpu.last)} ms';
  return 'frame interval $interval | GPU $gpuText (n=${frames.length})';
}
