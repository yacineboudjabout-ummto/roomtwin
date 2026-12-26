import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/engine/scan_engine.dart';
import 'package:roomtwin_core/src/scanning/scan_recorder.dart';

import '../support/engine.dart';
import '../support/simulated_phone.dart';

void main() {
  setUpAll(initEngineForTest);

  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('scans'));
  tearDown(() => folder.deleteSync(recursive: true));

  test('everything a scan was told ends up in one file', () async {
    final recorder = ScanRecorder(
      Directory('${folder.path}/new'),
      startedAt: DateTime.utc(2026, 12, 26, 9, 5, 7),
    );
    final scan = RoomScan(record: true);
    final phone = SimulatedPhone();
    for (final frame in phone.atCorner(SimulatedPhone.bedroom.first)) {
      scan.onReport(report: frame.report);
      recorder.keep(scan);
    }
    scan.mark();
    await recorder.finish(scan);

    final file = File('${folder.path}/new/scan-20261226-090507.jsonl');
    final lines = file.readAsLinesSync();
    expect(lines.first, '{"roomtwin_scan":1}');
    expect(lines.length, 1 + 15 + 1);
    expect(lines.last, '"mark"');
  });

  test('a scan is saved while it runs, not only at the end', () async {
    final recorder = ScanRecorder(folder, startedAt: DateTime.utc(2026));
    final scan = RoomScan(record: true);
    final phone = SimulatedPhone();
    for (var second = 0; second < 5; second++) {
      for (final frame in phone.atCorner(SimulatedPhone.bedroom.first)) {
        scan.onReport(report: frame.report);
        recorder.keep(scan);
      }
    }
    await recorder.written;
    final file = folder.listSync().single as File;
    expect(file.readAsLinesSync().length, greaterThan(50));
  });
}
