import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../engine/room_engine.dart';
import '../../engine/scan_engine.dart';
import '../../model/room.dart';
import '../../scanning/room_scanner.dart';
import '../../scanning/scan_recorder.dart';

/// Where the user is on the way to a finished scan.
enum ScanStage {
  checking,
  intro,
  unsupported,
  needsInstall,
  cameraDenied,
  cameraBlocked,
  starting,
  scanning,
  failed,
}

/// Why the last mark did not count. Exactly one of them is set.
typedef ScanProblem = ({ScanRefusal? refusal, EngineProblem? room});

/// Looks for the room in everything the scan has seen so far. Throws
/// EngineFailure when there is none yet.
typedef FindRoom = Future<FoundRoom> Function(RoomScan scan);

Future<FoundRoom> _findRoom(RoomScan scan) async {
  final seen = scan.snapshot();
  if (seen == null) {
    throw const EngineFailure(
      problem: EngineProblem.notEnoughSeen,
      detail: 'the floor is not found yet',
    );
  }
  try {
    return await findRoom(snapshot: seen);
  } finally {
    // Several megabytes, so it does not wait for the garbage collector.
    seen.dispose();
  }
}

final findRoomProvider = Provider<FindRoom>((ref) => _findRoom);

/// Connects the camera to the measuring engine.
class ScanController extends ChangeNotifier {
  ScanController(this._scanner, this._findRoom);

  final RoomScanner _scanner;
  final FindRoom _findRoom;
  ScannerSupport? _support;
  ScanSession? _session;
  StreamSubscription<ScanFrame>? _frames;
  RoomScan? _scan;
  ScanRecorder? _recorder;
  Timer? _problemTimer;
  Timer? _searchTimer;
  bool _isSearching = false;
  bool _disposed = false;

  ScanStage get stage => _stage;
  var _stage = ScanStage.checking;

  /// Why the stage is [ScanStage.failed].
  ScannerProblem? failure;

  /// What went wrong with the last mark, for a few seconds.
  ScanProblem? problem;

  /// The latest camera image, and what the engine makes of it. Separate from
  /// this notifier, because it changes with every image.
  final ValueNotifier<(ScanFrame, ScanView)?> latest = ValueNotifier(null);

  ScanSession? get session => _session;

  /// The phone finds the walls by itself. Otherwise the user marks corners.
  bool get isAutomatic => _isAutomatic;
  var _isAutomatic = false;

  /// Nothing to measure with has arrived for a while.
  bool get isDepthMissing => _emptySearches >= 12;
  var _emptySearches = 0;

  /// The phone only sees furniture and floor.
  bool get isTooLow => _searchProblem == EngineProblem.lookHigher;
  EngineProblem? _searchProblem;

  /// The room found so far, in automatic mode.
  FoundRoom? get found => _found;
  FoundRoom? _found;

  /// The phone knows none of the marked corners any more, and shows no sign of
  /// finding them again.
  bool get isLostForLong => _lostFor > 6;
  double _lostFor = 0;
  double? _lostSince;

  /// Gives up this scan and begins a new one.
  Future<void> startOver() async {
    await _close();
    await start();
  }

  /// Leaving now would lose work.
  bool get hasProgress =>
      _found != null || (latest.value?.$2.corners.isNotEmpty ?? false);

  Future<void> check() async {
    _show(ScanStage.checking);
    try {
      final support = _support = await _scanner.checkSupport();
      _show(
        support == ScannerSupport.unsupported
            ? ScanStage.unsupported
            : ScanStage.intro,
      );
    } on Exception catch (error, stack) {
      _fail(error, stack);
    }
  }

  /// Installs what is missing, asks for the camera, and starts it.
  Future<void> start() async {
    _show(ScanStage.starting);
    try {
      if (_support != ScannerSupport.ready) {
        final support = _support = await _scanner.install();
        if (support != ScannerSupport.ready) {
          return _show(
            support == ScannerSupport.unsupported
                ? ScanStage.unsupported
                : ScanStage.needsInstall,
          );
        }
      }
      final access = await _scanner.requestCamera();
      if (access != CameraAccess.granted) {
        return _show(
          access == CameraAccess.denied
              ? ScanStage.cameraDenied
              : ScanStage.cameraBlocked,
        );
      }
      if (_disposed) return;
      final recorder = await _newRecorder();
      final session = await _scanner.start();
      if (_disposed) return await session.stop();
      _session = session;
      _scan = RoomScan(
        record: recorder != null,
        depthRecording: session.hasDepth ? recorder?.depthPath : null,
      );
      _recorder = recorder?..describe(session.notes);
      latest.value = null;
      _frames = session.frames.listen(_onFrame, onError: _onCameraError);
      _show(ScanStage.scanning);
    } on Exception catch (error, stack) {
      _fail(error, stack);
    }
  }

  /// Null in the released app, which records nothing.
  Future<ScanRecorder?> _newRecorder() async {
    if (kReleaseMode) return null;
    final folder = await _scanner.recordingDirectory();
    return folder == null
        ? null
        : ScanRecorder(folder, startedAt: DateTime.now());
  }

  Future<void> openAppSettings() => _scanner.openAppSettings();

  Future<void> openPrivacyPolicy() => _scanner.openPrivacyPolicy();

  void _onFrame(ScanFrame frame) {
    final scan = _scan;
    if (scan == null) return;
    final view = scan.onReport(report: frame.report);
    final now = frame.report.seconds;
    if (view.hint == ScanHint.lost && view.corners.isNotEmpty) {
      _lostFor = now - (_lostSince ??= now);
    } else {
      _lostSince = null;
      _lostFor = 0;
    }
    latest.value = (frame, view);
    _recorder?.keep(scan);
  }

  Future<void> _search(RoomScan scan) async {
    _emptySearches = scan.depthImages == 0 ? _emptySearches + 1 : 0;
    if (_isSearching) return;
    _isSearching = true;
    FoundRoom? found;
    EngineProblem? problem;
    try {
      found = await _findRoom(scan);
    } on EngineFailure catch (failure) {
      problem = failure.problem;
      // Normal while the user is still walking. The screen says what to do.
      found = null;
    } finally {
      _isSearching = false;
    }
    if (_disposed || _scan != scan || !_isAutomatic) return;
    _found = found;
    _searchProblem = problem;
    notifyListeners();
  }

  /// The phone could try to find the walls by itself. Only before the first
  /// mark, because the two ways cannot be mixed.
  bool get canSearch =>
      !_isAutomatic &&
      (_session?.hasDepth ?? false) &&
      (latest.value?.$2.corners.isEmpty ?? true);

  /// Lets the phone look for the walls. Not where a scan begins: on a real
  /// phone it finished 3 rooms of 8, and marking corners 5 of 5.
  void searchWalls() {
    final (session, scan) = (_session, _scan);
    if (!canSearch || session == null || scan == null) return;
    _isAutomatic = true;
    unawaited(session.sendDepthTo(scan.depthId));
    _searchTimer = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => unawaited(_search(scan)),
    );
    notifyListeners();
  }

  /// Leaves the walls to the user, in the same scan.
  void markCorners() {
    _isAutomatic = false;
    _found = null;
    _searchTimer?.cancel();
    unawaited(_session?.sendDepthTo(null));
    notifyListeners();
  }

  void _onCameraError(Object error, StackTrace stack) => _fail(error, stack);

  /// Marks what the phone points at. True when it counted.
  bool mark() {
    final scan = _scan;
    if (scan == null) return false;
    final mark = scan.mark();
    final refusal = mark.refusal;
    if (refusal != null) {
      final room = mark.problem;
      _tell((refusal: room == null ? refusal : null, room: room));
      return false;
    }
    final anchor = mark.anchor;
    if (anchor != null) unawaited(_session?.addAnchor(anchor));
    _clearProblem();
    return true;
  }

  void undo() {
    final id = _scan?.undo();
    if (id != null) unawaited(_session?.removeAnchor(id));
    _clearProblem();
  }

  /// The measured room. Null, with [problem] set, when it cannot exist.
  Room? finish({double? typedCeiling}) {
    final scan = _scan;
    if (scan == null) return null;
    try {
      final found = _found;
      if (_isAutomatic && found != null) {
        return finishFoundRoom(found, typedCeiling: typedCeiling);
      }
      return finishScan(scan, typedCeiling: typedCeiling);
    } on EngineFailure catch (failure) {
      _tell((refusal: null, room: failure.problem));
      return null;
    }
  }

  void _tell(ScanProblem problem) {
    this.problem = problem;
    notifyListeners();
    _problemTimer?.cancel();
    _problemTimer = Timer(const Duration(seconds: 3), _clearProblem);
  }

  void _clearProblem() {
    _problemTimer?.cancel();
    if (problem == null || _disposed) return;
    problem = null;
    notifyListeners();
  }

  void _show(ScanStage stage) {
    if (_disposed) return;
    _stage = stage;
    notifyListeners();
  }

  void _fail(Object error, StackTrace stack) {
    final problem = failure = error is ScannerException
        ? error.problem
        : ScannerProblem.other;
    // A camera in use is not a fault of the app, and the screen says so.
    if (problem != ScannerProblem.cameraBusy) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'roomtwin_core',
          context: ErrorDescription('while scanning a room'),
        ),
      );
    }
    unawaited(_close());
    _show(ScanStage.failed);
  }

  /// Lets go of the camera and the scan.
  Future<void> _close() async {
    final session = _session;
    _session = null;
    final scan = _scan;
    if (scan != null) {
      unawaited(_recorder?.finish(scan));
      final problem = scan.takeRecordingProblem();
      if (problem != null) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: FileSystemException(problem),
            library: 'roomtwin_core',
            context: ErrorDescription('while recording depth'),
          ),
        );
      }
      scan.dispose();
    }
    _scan = null;
    _recorder = null;
    _searchTimer?.cancel();
    _emptySearches = 0;
    _searchProblem = null;
    _isAutomatic = false;
    _found = null;
    _lostSince = null;
    _lostFor = 0;
    _problemTimer?.cancel();
    problem = null;
    unawaited(_frames?.cancel());
    _frames = null;
    await session?.stop();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_close());
    latest.dispose();
    super.dispose();
  }
}
