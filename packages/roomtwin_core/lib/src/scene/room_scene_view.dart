import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

import '../data/providers.dart';
import '../engine/furniture_engine.dart';
import '../engine/room_engine.dart';
import '../furniture/category_look.dart';
import '../furniture/item_shapes.dart';
import '../l10n/generated/app_localizations.dart';
import '../light/compass.dart';
import '../light/lamps.dart';
import '../light/room_day.dart';
import '../light/room_light.dart';
import '../model/design.dart';
import '../model/item.dart';
import '../model/room.dart';
import '../plan/plan_view.dart' show ItemDragHandler, snapReach;
import '../rendering/linear_color.dart';
import '../rendering/scene_mesh.dart';
import '../rendering/scene_renderer.dart';
import '../theme/tokens.dart';
import '../widgets/message_view.dart';
import 'orbit_camera.dart';

/// Soft light from above and one side, so each wall has its own shade. For
/// rooms whose place and direction are not known.
final roomAmbient = AmbientLight(
  lux: 33000,
  gradient: Vector3(0.15, 0.2, 0.08),
);

/// The room in 3D. Drag to walk around it, or drag the selected furniture.
class RoomSceneView extends ConsumerStatefulWidget {
  const RoomSceneView({
    required this.design,
    required this.active,
    required this.selectedItem,
    required this.hasConflict,
    required this.onSelectItem,
    required this.itemDrag,
    required this.day,
    required this.moment,
    super.key,
  });

  final Design design;

  /// Null for a room without a place or direction, which gets soft light only.
  final RoomDay? day;
  final ValueListenable<RoomMoment> moment;
  final int? selectedItem;

  /// The selected item is in the way of something.
  final bool hasConflict;
  final ValueChanged<int?> onSelectItem;
  final ItemDragHandler itemDrag;

  Room get room => design.room;

  /// False while another view covers this one.
  final bool active;

  @override
  ConsumerState<RoomSceneView> createState() => RoomSceneViewState();
}

/// Public for [capture].
class RoomSceneViewState extends ConsumerState<RoomSceneView> {
  SceneRenderer? _renderer;
  bool _failed = false;

  /// Renderer calls run one after another, in order.
  Future<void> _work = Future.value();
  final _shown = <SceneObjectId>[];
  final _items = <_ShownItem>[];
  _ShownItem? _halo;
  Color? _haloColor;
  Color? _outside;
  bool _itemsQueued = false;
  bool _lightQueued = false;

  /// Lamps and shadows a phone can show at 30 frames a second or more. Starts
  /// full and is reduced once if the phone is too slow.
  SceneQuality _quality = SceneQuality.full;
  Timer? _speedCheck;
  int _slowChecks = 0;

  /// Where the finger holds the item, from its middle, and at what height.
  ({double x, double z, double y})? _grip;
  RoomTwinTokens? _tokens;

  Size _size = Size.zero;
  OrbitCamera? _camera;

  /// Until the user moves the camera, it keeps the whole room in view.
  bool _cameraMoved = false;
  bool _cameraQueued = false;
  late OrbitCamera _gestureCamera;
  var _lastScale = 1.0;

  /// Where the finger touched, before the drag was recognised.
  Offset _down = Offset.zero;

  @override
  void initState() {
    super.initState();
    widget.moment.addListener(_showLight);
    unawaited(_start());
  }

  Future<void> _start() async {
    final create = ref.read(createSceneRendererProvider);
    try {
      final renderer = await create();
      if (!mounted) return await renderer.dispose();
      await renderer.setAmbient(roomAmbient);
      await renderer.setQuality(_quality);
      if (!mounted) return await renderer.dispose();
      setState(() => _renderer = renderer);
      _showRoom();
      _showItems();
      _showLight();
      _moveCamera();
      _setActive();
    } on Exception catch (error, stack) {
      _report(error, stack);
      if (mounted) setState(() => _failed = true);
    }
  }

  /// A picture of the view, after everything asked for so far is drawn. Null
  /// when there is no view. The caller disposes of it.
  Future<ui.Image?> capture() async {
    final renderer = _renderer;
    if (renderer == null || _failed) return null;
    await _work;
    return mounted ? renderer.capture() : null;
  }

  /// See [OrbitCamera.quarterTurns].
  int get quarterTurns => _camera?.quarterTurns ?? 0;

  /// Walks around or closer in one step, for those who cannot drag.
  void _step(OrbitCamera Function(OrbitCamera camera) change) {
    final camera = _camera;
    if (camera == null) return;
    _cameraMoved = true;
    _camera = change(camera);
    _moveCamera();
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
    _speedCheck?.cancel();
    if (active && _quality == SceneQuality.full) {
      _speedCheck = Timer.periodic(
        const Duration(seconds: 2),
        (_) => _queue(_checkSpeed),
      );
    }
  }

  /// Two slow checks in a row, so that one hiccup changes nothing.
  Future<void> _checkSpeed(SceneRenderer renderer) async {
    final time = await renderer.frameTime();
    if (time == null || _quality == SceneQuality.reduced) return;
    _slowChecks = time.inMilliseconds > 30 ? _slowChecks + 1 : 0;
    if (_slowChecks < 2) return;
    _quality = SceneQuality.reduced;
    _speedCheck?.cancel();
    await renderer.setQuality(_quality);
    _showLight();
  }

  /// Sends the newest light only, however fast the slider moves.
  void _showLight() {
    if (_lightQueued || _renderer == null) return;
    _lightQueued = true;
    _queue((renderer) async {
      _lightQueued = false;
      if (!mounted) return;
      final day = widget.day;
      if (day == null) {
        await renderer.setSun(null);
        await renderer.setLamps(const []);
        await renderer.setAmbient(roomAmbient);
        await renderer.setExposure(roomAmbient.lux);
        await _showGlow(renderer, null);
        await _showOutside(renderer, 1);
        return;
      }
      final minutes = widget.moment.value.minutes.clamp(0, day.length - 1);
      final sky = day.skyOf(minutes);
      final light = RoomLight.of(
        widget.design,
        sky,
        lampLimit: _quality == SceneQuality.full ? 8 : 3,
      );
      await renderer.setSun(light.sun);
      await renderer.setLamps(light.lamps);
      await renderer.setAmbient(light.ambient);
      await renderer.setExposure(light.exposure);
      await _showGlow(
        renderer,
        RoomLight.areLampsLit(sky) ? light.exposure : null,
      );
      await _showOutside(renderer, light.outside);
    });
  }

  /// The surroundings darken with the evening.
  Future<void> _showOutside(SceneRenderer renderer, double brightness) async {
    final tokens = _tokens;
    if (tokens == null) return;
    final color = Color.lerp(
      const Color(0xFF0A1220),
      tokens.sceneBackground,
      brightness,
    )!;
    if (color == _outside) return;
    _outside = color;
    await renderer.setBackground(color);
  }

  /// Lets the shades of lamps shine. Null when they are off.
  Future<void> _showGlow(SceneRenderer renderer, double? exposure) async {
    for (final (index, shown) in _items.indexed) {
      if (shown.glowing.isEmpty || index >= widget.design.items.length) {
        continue;
      }
      final light = lightOf(widget.design.items[index]);
      final isOn = light != null && light.isOn && exposure != null;
      // A shade has about a tenth of a square metre.
      final strength = isOn
          ? (light.lumens * 1.5 / exposure).clamp(0.5, 3.0)
          : 0.0;
      for (final id in shown.glowing) {
        await renderer.setGlow(
          id,
          isOn ? lightColor(light).linear : Colors.black.linear,
          strength,
        );
      }
    }
  }

  void _showRoom() {
    final tokens = _tokens;
    if (tokens == null) return;
    final meshes = buildRoomMeshes(widget.room);
    final parts = [
      _mesh(meshes.floor, tokens.sceneFloor),
      _mesh(meshes.walls, tokens.sceneWall),
      _mesh(meshes.base, tokens.ink),
      _mesh(
        meshes.lightBlockers,
        tokens.ink,
        visibility: MeshVisibility.shadowOnly,
      ),
    ];
    _queue((renderer) async {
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

  /// Brings the scene in line with the newest furniture, however many changes
  /// arrived in between. Shapes that stay are moved, not built again.
  void _showItems() {
    if (_itemsQueued || _renderer == null) return;
    _itemsQueued = true;
    _queue((renderer) async {
      _itemsQueued = false;
      final tokens = _tokens;
      if (tokens == null || !mounted) return;
      final wanted = widget.design.items;
      final free = [..._items];
      _items.clear();
      for (final item in wanted) {
        final match = free.indexWhere((shown) => shown.looksLike(item, tokens));
        if (match >= 0) {
          final shown = free.removeAt(match);
          _items.add(shown);
          await shown.moveTo(renderer, item);
        } else {
          _items.add(
            await _ShownItem.add(
              renderer,
              item,
              tokens,
              [
                for (final EngineItemMesh(:role, :mesh) in ItemShapes.meshes(
                  item,
                ))
                  _mesh(
                    mesh,
                    roleColor(role, tokens, categoryOf(item.catalogId)),
                    roughness: role == EngineRole.screen ? 0.25 : 0.85,
                  ),
              ],
              {
                for (final (index, part) in ItemShapes.meshes(item).indexed)
                  if (part.role == EngineRole.glow) index,
              },
            ),
          );
        }
      }
      for (final gone in free) {
        await gone.remove(renderer);
      }
      await _showHalo(renderer, tokens);
      // Lamps may have moved, come or gone.
      _showLight();
    });
  }

  /// A coloured mat under the selected item.
  Future<void> _showHalo(SceneRenderer renderer, RoomTwinTokens tokens) async {
    final index = widget.selectedItem;
    final item = index != null && index < widget.design.items.length
        ? widget.design.items[index]
        : null;
    final color = widget.hasConflict ? tokens.redline : tokens.action;
    final halo = _halo;
    if (halo != null &&
        item != null &&
        halo.looksLike(item, tokens) &&
        _haloColor == color) {
      await halo.moveTo(renderer, item);
      return;
    }
    _halo = null;
    _haloColor = color;
    if (item != null) {
      final box = SceneMesh.box(
        width: item.size.width + 0.1,
        height: 0.006,
        depth: item.size.depth + 0.1,
        material: _material(color, 0.9),
      );
      _halo = await _ShownItem.add(renderer, item, tokens, [box], const {});
    }
    await halo?.remove(renderer);
  }

  SceneMesh _mesh(
    EngineMesh mesh,
    Color color, {
    MeshVisibility visibility = MeshVisibility.visible,
    double roughness = 0.9,
  }) => SceneMesh(
    positions: mesh.positions,
    normals: mesh.normals,
    indices: mesh.indices,
    material: _material(color, roughness),
    visibility: visibility,
  );

  static SurfaceMaterial _material(Color color, double roughness) =>
      SurfaceMaterial(
        red: color.linear.red,
        green: color.linear.green,
        blue: color.linear.blue,
        roughness: roughness,
      );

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

  int? _itemAt(Offset point) {
    final camera = _camera!;
    EngineVector vector(Vector3 v) => EngineVector(x: v.x, y: v.y, z: v.z);
    return pickItem(
      widget.design.items,
      vector(camera.eye),
      vector(camera.rayAt(point, _size)),
    );
  }

  /// Where a finger points at a given height, or null when it points up.
  Vector3? _pointAt(Offset finger, double height) {
    final camera = _camera!;
    final ray = camera.rayAt(finger, _size);
    if (ray.y > -0.02) return null;
    return camera.eye + ray * ((height - camera.eye.y) / ray.y);
  }

  void _gestureStart(ScaleStartDetails details) {
    _gestureCamera = _camera!;
    _lastScale = 1;
    final selected = widget.selectedItem;
    if (selected == null || details.pointerCount != 1) return;
    // Only the selected item moves, so walking around never shifts furniture.
    if (_itemAt(_down) != selected) return;
    final item = widget.design.items[selected];
    if (item.locked) return;
    final held = _pointAt(_down, item.y);
    if (held == null) return;
    _grip = (x: held.x - item.x, z: held.z - item.z, y: item.y);
    widget.itemDrag.start(selected);
  }

  void _gestureEnd(ScaleEndDetails _) {
    if (_grip == null) return;
    _grip = null;
    widget.itemDrag.end();
  }

  void _gestureUpdate(ScaleUpdateDetails details) {
    final grip = _grip;
    if (grip != null) {
      final at = _pointAt(details.localFocalPoint, grip.y);
      if (at == null) return;
      final pixelsPerMetre =
          _size.height / (2 * _camera!.distance * OrbitCamera.tanHalfHeight);
      widget.itemDrag.moveTo(
        at.x - grip.x,
        at.z - grip.z,
        tolerance: snapReach / pixelsPerMetre,
      );
      return;
    }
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
    if (_renderer != null) {
      _showRoom();
      _showItems();
      _showLight();
    }
  }

  @override
  void didUpdateWidget(RoomSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room != widget.room) {
      _showRoom();
      if (!_cameraMoved && !_size.isEmpty) {
        _camera = OrbitCamera.fit(widget.room, _size);
        _moveCamera();
      }
    }
    if (oldWidget.design != widget.design ||
        oldWidget.selectedItem != widget.selectedItem ||
        oldWidget.hasConflict != widget.hasConflict) {
      _showItems();
    }
    if (oldWidget.moment != widget.moment) {
      oldWidget.moment.removeListener(_showLight);
      widget.moment.addListener(_showLight);
    }
    if (oldWidget.day != widget.day || oldWidget.room != widget.room) {
      _showLight();
    }
    if (oldWidget.active != widget.active) _setActive();
  }

  @override
  void dispose() {
    widget.moment.removeListener(_showLight);
    _speedCheck?.cancel();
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
      _items.clear();
      _halo = null;
      _outside = null;
      _itemsQueued = false;
      _lightQueued = false;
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
        final view = Semantics(
          label: l10n.sceneDescription,
          child: Listener(
            onPointerDown: (event) => _down = event.localPosition,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onScaleStart: _gestureStart,
              onTapUp: (details) =>
                  widget.onSelectItem(_itemAt(details.localPosition)),
              onScaleUpdate: _gestureUpdate,
              onScaleEnd: _gestureEnd,
              child: renderer == null
                  ? const Center(child: CircularProgressIndicator())
                  : renderer.buildView(),
            ),
          ),
        );
        if (renderer == null) return view;
        return Stack(
          fit: StackFit.expand,
          children: [
            view,
            Padding(
              padding: const EdgeInsets.all(Gap.s),
              child: Align(
                alignment: AlignmentDirectional.topEnd,
                child: _ViewButtons(onStep: _step),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Looks around with taps.
class _ViewButtons extends StatelessWidget {
  const _ViewButtons({required this.onStep});

  final void Function(OrbitCamera Function(OrbitCamera camera) change) onStep;

  static const _turn = math.pi / 6;
  static const _zoom = 1.25;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = RoomTwinTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.sheet,
        borderRadius: BorderRadius.circular(10),
      ),
      // Takes a second column where there is little height.
      child: Wrap(
        direction: Axis.vertical,
        children: [
          for (final (icon, label, change) in [
            // The room seems to turn the other way than the viewer walks.
            (
              Icons.rotate_left,
              l10n.viewLeft,
              (OrbitCamera c) => c.orbited(-_turn, 0),
            ),
            (
              Icons.rotate_right,
              l10n.viewRight,
              (OrbitCamera c) => c.orbited(_turn, 0),
            ),
            (Icons.add, l10n.viewCloser, (OrbitCamera c) => c.zoomed(_zoom)),
            (
              Icons.remove,
              l10n.viewFurther,
              (OrbitCamera c) => c.zoomed(1 / _zoom),
            ),
          ])
            IconButton(
              tooltip: label,
              icon: Icon(icon),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => onStep(change),
            ),
        ],
      ),
    );
  }
}

/// An item in the scene: its meshes, and what they were built from.
class _ShownItem {
  _ShownItem._(this._item, this._tokens, this._ids, this.glowing);

  static Future<_ShownItem> add(
    SceneRenderer renderer,
    Item item,
    RoomTwinTokens tokens,
    List<SceneMesh> meshes,
    Set<int> glowing,
  ) async {
    final ids = [
      for (final mesh in meshes)
        await renderer.add(mesh, transform: _place(item)),
    ];
    return _ShownItem._(item, tokens, ids, [for (final i in glowing) ids[i]]);
  }

  Item _item;
  final RoomTwinTokens _tokens;
  final List<SceneObjectId> _ids;

  /// Parts that shine when the lamp is on.
  final List<SceneObjectId> glowing;

  bool looksLike(Item item, RoomTwinTokens tokens) =>
      _item.catalogId == item.catalogId &&
      _item.size == item.size &&
      identical(_tokens, tokens);

  Future<void> moveTo(SceneRenderer renderer, Item item) async {
    final stays =
        _item.x == item.x &&
        _item.y == item.y &&
        _item.z == item.z &&
        _item.rotation == item.rotation;
    _item = item;
    if (stays) return;
    for (final id in _ids) {
      await renderer.move(id, _place(item));
    }
  }

  Future<void> remove(SceneRenderer renderer) async {
    for (final id in _ids) {
      await renderer.remove(id);
    }
  }

  static Matrix4 _place(Item item) =>
      Matrix4.translationValues(item.x, item.y, item.z)..rotateY(item.rotation);
}
