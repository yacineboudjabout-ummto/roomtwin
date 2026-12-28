import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../model/room.dart';
import '../../routing/router.dart';
import '../../scanning/room_scanner.dart';
import '../../theme/tokens.dart';
import '../../widgets/message_view.dart';
import '../../widgets/run_and_report.dart';
import '../room/sheets.dart';
import 'scan_controller.dart';
import 'scan_intro.dart';
import 'scan_overlay.dart';
import 'scan_panel.dart';

/// Measures a room with the camera, one marked corner at a time.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  late final _scan = ScanController(
    ref.read(roomScannerProvider),
    ref.read(findRoomProvider),
  )..addListener(_onChanged);
  bool _isUpright = false;

  @override
  void initState() {
    super.initState();
    _scan.latest.addListener(_onImage);
    unawaited(_scan.check());
  }

  /// The camera says what shape its picture has.
  void _onImage() {
    final shape = _scan.latest.value?.$1.shape;
    if (shape == null || (shape - _shape).abs() < 0.005) return;
    setState(() => _knownShape = shape);
  }

  @override
  void dispose() {
    _scan.latest.removeListener(_onImage);
    _scan
      ..removeListener(_onChanged)
      ..dispose();
    if (_isUpright) unawaited(SystemChrome.setPreferredOrientations(const []));
    super.dispose();
  }

  void _onChanged() {
    final isScanning = _scan.stage == ScanStage.scanning;
    if (isScanning != _isUpright) {
      // Turning the picture halfway through a scan only confuses.
      _isUpright = isScanning;
      unawaited(
        SystemChrome.setPreferredOrientations([
          if (isScanning) DeviceOrientation.portraitUp,
        ]),
      );
    }
    setState(() {});
  }

  void _mark() {
    unawaited(
      _scan.mark() ? HapticFeedback.mediumImpact() : HapticFeedback.vibrate(),
    );
  }

  Future<void> _save(Room? room) async {
    if (room == null) return;
    final name = AppLocalizations.of(context).defaultRoomName;
    final id = await runAndReport(
      context,
      () => ref.read(projectRepositoryProvider).create(name: name, room: room),
    );
    if (id != null && mounted) context.go(Routes.room(id));
  }

  Future<void> _finishFound() =>
      _scan.found?.ceiling == null ? _typeCeiling() : _save(_scan.finish());

  Future<void> _typeCeiling() async {
    Room? room;
    await showLengthSheet(
      context,
      title: AppLocalizations.of(context).ceilingHeight,
      onSave: (metres) async {
        room = _scan.finish(typedCeiling: metres);
        if (room != null || !mounted) return null;
        return AppLocalizations.of(context).problemCeiling;
      },
    );
    if (mounted) await _save(room);
  }

  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final leaves = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.leaveScanTitle),
        content: Text(l10n.leaveScanBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.leave),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepScanning),
          ),
        ],
      ),
    );
    if (leaves == true && mounted) context.go(Routes.rooms);
  }

  @override
  Widget build(BuildContext context) {
    final isScanning = _scan.stage == ScanStage.scanning;
    return ValueListenableBuilder(
      valueListenable: _scan.latest,
      // Built once, not for every camera image.
      child: Scaffold(
        extendBodyBehindAppBar: isScanning,
        appBar: AppBar(
          backgroundColor: isScanning ? Colors.transparent : null,
          leading: isScanning ? const _BackOnPicture() : null,
          title: isScanning
              ? null
              : Text(AppLocalizations.of(context).scanRoom),
        ),
        body: _body(),
      ),
      builder: (context, _, screen) => PopScope(
        canPop: !(isScanning && _scan.hasProgress),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_confirmLeave());
        },
        child: screen!,
      ),
    );
  }

  Widget _body() {
    final l10n = AppLocalizations.of(context);
    void draw() => context.go(Routes.newRoom);
    void start() => unawaited(_scan.start());
    switch (_scan.stage) {
      case ScanStage.checking || ScanStage.starting:
        return const Center(child: CircularProgressIndicator());
      case ScanStage.intro:
        return ScanIntro(
          onStart: start,
          onDraw: draw,
          onPrivacyPolicy: () => unawaited(_scan.openPrivacyPolicy()),
        );
      case ScanStage.unsupported:
        return MessageView(
          icon: Icons.no_photography_outlined,
          title: l10n.scanUnsupportedTitle,
          body: l10n.scanUnsupportedBody,
          actionLabel: l10n.drawRoom,
          onAction: draw,
        );
      case ScanStage.needsInstall:
        return MessageView(
          icon: Icons.extension_outlined,
          title: l10n.scanNeedsArTitle,
          body: l10n.scanNeedsArBody,
          actionLabel: l10n.install,
          onAction: start,
          secondLabel: l10n.drawRoom,
          onSecond: draw,
        );
      case ScanStage.cameraDenied:
        return MessageView(
          icon: Icons.photo_camera_outlined,
          title: l10n.cameraDeniedTitle,
          body: l10n.cameraDeniedBody,
          actionLabel: l10n.allowCamera,
          onAction: start,
          secondLabel: l10n.drawRoom,
          onSecond: draw,
        );
      case ScanStage.cameraBlocked:
        return MessageView(
          icon: Icons.photo_camera_outlined,
          title: l10n.cameraDeniedTitle,
          body: l10n.cameraBlockedBody,
          actionLabel: l10n.openPhoneSettings,
          onAction: () => unawaited(_scan.openAppSettings()),
          secondLabel: l10n.tryAgain,
          onSecond: start,
        );
      case ScanStage.failed:
        final (title, body) = switch (_scan.failure) {
          ScannerProblem.cameraBusy => (
            l10n.cameraBusyTitle,
            l10n.cameraBusyBody,
          ),
          ScannerProblem.arUnavailable => (
            l10n.scanNeedsArTitle,
            l10n.scanNeedsArBody,
          ),
          _ => (l10n.scanFailedTitle, l10n.scanFailedBody),
        };
        return MessageView(
          icon: Icons.error_outline,
          title: title,
          body: body,
          actionLabel: l10n.tryAgain,
          onAction: start,
          secondLabel: l10n.drawRoom,
          onSecond: draw,
        );
      case ScanStage.scanning:
        return _camera();
    }
  }

  Widget _camera() {
    final tokens = RoomTwinTokens.of(context);
    return ColoredBox(
      color: tokens.sheet,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // All of the picture, and enough room for words and buttons below.
          final height = constraints.maxHeight;
          final larger = MediaQuery.textScalerOf(context)
              .scale(10)
              .clamp(10.0, 15.0);
          final words = (height * 0.4).clamp(230.0, 320.0) * larger / 10;
          final shape = _shape;
          final picture = math.min(
            constraints.maxWidth / shape,
            math.max(height - words, height * 0.4),
          );
          return Column(
            children: [
              Container(
                height: picture,
                width: double.infinity,
                color: Colors.black,
                child: Center(
                  child: AspectRatio(aspectRatio: shape, child: _picture()),
                ),
              ),
              Expanded(child: _panel()),
            ],
          );
        },
      ),
    );
  }

  /// Three to four until the first image says better.
  double get _shape => _knownShape ?? 0.75;
  double? _knownShape;

  Widget _picture() {
    final tokens = RoomTwinTokens.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        _scan.session!.buildPreview(),
        ExcludeSemantics(
          child: ValueListenableBuilder(
            valueListenable: _scan.latest,
            builder: (context, latest, _) => latest == null
                ? const SizedBox.expand()
                : CustomPaint(
                    size: Size.infinite,
                    painter: ScanOverlayPainter(
                      frame: latest.$1,
                      view: latest.$2,
                      found: _scan.found,
                      showAim: !_scan.isAutomatic,
                      tokens: tokens,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _panel() => ValueListenableBuilder(
    valueListenable: _scan.latest,
    builder: (context, latest, _) => _scan.isAutomatic
        ? AutoScanPanel(
            view: latest?.$2,
            found: _scan.found,
            isDepthMissing: _scan.isDepthMissing,
            isTooLow: _scan.isTooLow,
            isHot: latest?.$1.isHot ?? false,
            problem: _scan.problem,
            onFinish: () => unawaited(_finishFound()),
            onMarkCorners: _scan.markCorners,
          )
        : ScanPanel(
            view: latest?.$2,
            isHot: latest?.$1.isHot ?? false,
            problem: _scan.problem,
            isLostForLong: _scan.isLostForLong,
            onMark: _mark,
            onUndo: _scan.undo,
            onTypeCeiling: () => unawaited(_typeCeiling()),
            onFinish: () => unawaited(_save(_scan.finish())),
            onStartOver: () => unawaited(_scan.startOver()),
            onSearch: _scan.canSearch ? _scan.searchWalls : null,
          ),
  );
}

/// Stays visible on any camera picture.
class _BackOnPicture extends StatelessWidget {
  const _BackOnPicture();

  @override
  Widget build(BuildContext context) {
    final tokens = RoomTwinTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(4),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: tokens.sheet,
          shape: const CircleBorder(),
        ),
        child: BackButton(color: tokens.ink),
      ),
    );
  }
}
