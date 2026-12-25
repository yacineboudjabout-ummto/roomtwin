import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../data/providers.dart';
import '../engine/room_engine.dart';
import '../l10n/generated/app_localizations.dart';
import '../model/room.dart';
import '../rendering/scene_mesh.dart';
import '../rendering/scene_renderer.dart';
import '../theme/tokens.dart';
import '../widgets/message_view.dart';
import 'orbit_camera.dart';

/// The room in 3D. Drag to walk around it.
class RoomSceneView extends ConsumerStatefulWidget {
  const RoomSceneView({required this.room, required this.active, super.key});

  final Room room;

  /// False while another view covers this one.
  final bool active;

  @override
  ConsumerState<RoomSceneView> createState() => _RoomSceneViewState();
}

class _RoomSceneViewState extends ConsumerState<RoomSceneView> {
  SceneRenderer? _renderer;
  bool _failed = false;

  /// Renderer calls run one after another, in order.
  Future<void> _work = Future.value();
  final _shown = <SceneObjectId>[];
  RoomTwinTokens? _tokens;

  Size _size = Size.zero;
  OrbitCamera? _camera;

  /// Until the user moves the camera, it keeps the whole room in view.
  bool _cameraMoved = false;
  bool _cameraQueued = false;
  late OrbitCamera _gestureCamera;
  var _lastScale = 1.0;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final create = ref.read(createSceneRendererProvider);
    try {
      final renderer = await create();
      if (!mounted) return await renderer.dispose();
      await renderer.setAmbient(
        AmbientLight(lux: 26000, gradient: Vector3(0.22, 0.35, 0.12)),
      );
      if (!mounted) return await renderer.dispose();
      setState(() => _renderer = renderer);
      _showRoom();
      _moveCamera();
      _setActive();
    } on Exception catch (error, stack) {
      _report(error, stack);
      if (mounted) setState(() => _failed = true);
    }
  }

  void _report(Object error, StackTrace stack) => FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'roomtwin_core',
      context: ErrorDescription('while drawing the 3D room'),
    ),
  );

  void _queue(Future<void> Function(SceneRenderer renderer) step) {
    final renderer = _renderer;
    if (renderer == null) return;
    _work = _work.then((_) => step(renderer)).catchError((
      Object error,
      StackTrace stack,
    ) {
      _report(error, stack);
      if (mounted) setState(() => _failed = true);
    });
  }

  void _setActive() {
    final active = widget.active;
    _queue((renderer) => renderer.setActive(active));
  }

  void _showRoom() {
    final tokens = _tokens;
    if (tokens == null) return;
    final meshes = buildRoomMeshes(widget.room);
    final parts = [
      _mesh(meshes.floor, Color.lerp(tokens.background, tokens.pencil, 0.35)!),
      _mesh(meshes.walls, tokens.sheet),
      _mesh(meshes.base, tokens.ink),
      _mesh(
        meshes.lightBlockers,
        tokens.ink,
        visibility: MeshVisibility.shadowOnly,
      ),
    ];
    _queue((renderer) async {
      await renderer.setBackground(tokens.background);
      final old = [..._shown];
      _shown.clear();
      for (final part in parts) {
        _shown.add(await renderer.add(part));
      }
      // The old room goes last, so the view is never empty in between.
      for (final id in old) {
        await renderer.remove(id);
      }
    });
  }

  SceneMesh _mesh(
    EngineMesh mesh,
    Color color, {
    MeshVisibility visibility = MeshVisibility.visible,
  }) => SceneMesh(
    positions: mesh.positions,
    normals: mesh.normals,
    indices: mesh.indices,
    material: SurfaceMaterial(
      red: _linear(color.r),
      green: _linear(color.g),
      blue: _linear(color.b),
      roughness: 0.9,
    ),
    visibility: visibility,
  );

  /// Screen colours are gamma-encoded; light adds up in linear values.
  static double _linear(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  /// Sends the newest camera only, however many drags arrive in between.
  void _moveCamera() {
    if (_cameraQueued || _camera == null) return;
    _cameraQueued = true;
    _queue((renderer) {
      _cameraQueued = false;
      final camera = _camera!;
      return renderer.lookAt(from: camera.eye, target: camera.target);
    });
    if (_renderer == null) _cameraQueued = false;
  }

  void _gestureStart(ScaleStartDetails _) {
    _gestureCamera = _camera!;
    _lastScale = 1;
  }

  void _gestureUpdate(ScaleUpdateDetails details) {
    final by = details.focalPointDelta;
    if (details.pointerCount == 1) {
      // A drag across the screen is half a turn.
      _gestureCamera = _gestureCamera.orbited(
        -by.dx / _size.width * math.pi,
        by.dy / _size.height * math.pi,
      );
    } else {
      _gestureCamera = _gestureCamera
          .panned(_size, by.dx, by.dy)
          .zoomed(details.scale / _lastScale);
      _lastScale = details.scale;
    }
    _cameraMoved = true;
    _camera = _gestureCamera;
    _moveCamera();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = RoomTwinTokens.of(context);
    if (tokens == _tokens) return;
    _tokens = tokens;
    if (_renderer != null) _showRoom();
  }

  @override
  void didUpdateWidget(RoomSceneView old) {
    super.didUpdateWidget(old);
    if (old.room != widget.room) {
      _showRoom();
      if (!_cameraMoved && !_size.isEmpty) {
        _camera = OrbitCamera.fit(widget.room, _size);
        _moveCamera();
      }
    }
    if (old.active != widget.active) _setActive();
  }

  @override
  void dispose() {
    final renderer = _renderer;
    if (renderer != null) unawaited(_work.whenComplete(renderer.dispose));
    super.dispose();
  }

  void _retry() {
    final broken = _renderer;
    if (broken != null) unawaited(_work.whenComplete(broken.dispose));
    setState(() {
      _renderer = null;
      _failed = false;
      _shown.clear();
      _cameraQueued = false;
      _work = Future.value();
    });
    unawaited(_start());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_failed) {
      return MessageView(
        title: l10n.sceneFailed,
        actionLabel: l10n.tryAgain,
        onAction: _retry,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.biggest != _size) {
          _size = constraints.biggest;
          _camera ??= OrbitCamera.fit(widget.room, _size);
        }
        final renderer = _renderer;
        return Semantics(
          label: l10n.sceneDescription,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onScaleStart: _gestureStart,
            onScaleUpdate: _gestureUpdate,
            child: renderer == null
                ? const Center(child: CircularProgressIndicator())
                : renderer.buildView(),
          ),
        );
      },
    );
  }
}
