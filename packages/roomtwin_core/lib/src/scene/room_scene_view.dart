import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;

import '../data/providers.dart';
import '../engine/furniture_engine.dart';
import '../engine/room_engine.dart';
import '../furniture/item_shapes.dart';
import '../l10n/generated/app_localizations.dart';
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

/// Soft light from above and one side, so each wall has its own shade. Real
/// sunlight and lamps come with the lighting screen.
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
    super.key,
  });

  final Design design;
  final int? selectedItem;

  /// The selected item is in the way of something.
  final bool hasConflict;
  final ValueChanged<int?> onSelectItem;
  final ItemDragHandler itemDrag;

  Room get room => design.room;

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
  final _items = <_ShownItem>[];
  _ShownItem? _halo;
  Color? _haloColor;
  bool _itemsQueued = false;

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
    unawaited(_start());
  }

  Future<void> _start() async {
    final create = ref.read(createSceneRendererProvider);
    try {
      final renderer = await create();
      if (!mounted) return await renderer.dispose();
      await renderer.setAmbient(roomAmbient);
      if (!mounted) return await renderer.dispose();
      setState(() => _renderer = renderer);
      _showRoom();
      _showItems();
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
      await renderer.setBackground(tokens.sceneBackground);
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
            await _ShownItem.add(renderer, item, tokens, [
              for (final EngineItemMesh(:role, :mesh) in ItemShapes.meshes(
                item,
              ))
                _mesh(
                  mesh,
                  roleColor(role, tokens),
                  roughness: role == EngineRole.screen ? 0.25 : 0.85,
                ),
            ]),
          );
        }
      }
      for (final gone in free) {
        await gone.remove(renderer);
      }
      await _showHalo(renderer, tokens);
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
      _halo = await _ShownItem.add(renderer, item, tokens, [box]);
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
    }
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
    if (old.design != widget.design ||
        old.selectedItem != widget.selectedItem ||
        old.hasConflict != widget.hasConflict) {
      _showItems();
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
      _items.clear();
      _halo = null;
      _itemsQueued = false;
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
      },
    );
  }
}

/// An item in the scene: its meshes, and what they were built from.
class _ShownItem {
  _ShownItem._(this._item, this._tokens, this._ids);

  static Future<_ShownItem> add(
    SceneRenderer renderer,
    Item item,
    RoomTwinTokens tokens,
    List<SceneMesh> meshes,
  ) async => _ShownItem._(item, tokens, [
    for (final mesh in meshes)
      await renderer.add(mesh, transform: _place(item)),
  ]);

  Item _item;
  final RoomTwinTokens _tokens;
  final List<SceneObjectId> _ids;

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
