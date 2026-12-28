import 'dart:math' as math;
import 'dart:ui' as ui;

import '../../export/model_file.dart';
import '../../export/pdf.dart';
import '../../export/room_file.dart';
import '../../furniture/catalog.dart';
import 'plan_sheet.dart';

/// What a room can be turned into.
enum ExportKind { pdf, picture, model }

/// Makes the file. Throws an Exception when that is not possible.
Future<RoomFile> makeRoomFile(PlanSheet sheet, ExportKind kind) async {
  final l10n = sheet.format.l10n;
  switch (kind) {
    case ExportKind.pdf:
      return RoomFile(
        name: fileNameFor(sheet.name, 'pdf'),
        mimeType: 'application/pdf',
        bytes: await buildPdf(
          sheet.pages,
          title: sheet.name,
          language: l10n.localeName,
          created: DateTime.now(),
        ),
      );
    case ExportKind.picture:
      return pictureFile(sheet.name, await _imageOf(sheet.picture));
    case ExportKind.model:
      return RoomFile(
        name: fileNameFor(sheet.name, 'glb'),
        mimeType: 'model/gltf-binary',
        bytes: await buildModelFile(sheet.design, [
          for (final item in sheet.design.items) itemName(l10n, item),
        ]),
      );
  }
}

/// Packs [image] as a PNG file and disposes of it.
Future<RoomFile> pictureFile(String room, ui.Image image) async {
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw Exception('the picture could not be packed');
    return RoomFile(
      name: fileNameFor(room, 'png'),
      mimeType: 'image/png',
      bytes: data.buffer.asUint8List(),
    );
  } finally {
    image.dispose();
  }
}

/// About 2400 dots on the long side: sharp on a phone, small enough to send.
Future<ui.Image> _imageOf(DrawnPage page) async {
  final scale = (2400 / math.max(page.size.width, page.size.height)).clamp(
    1.0,
    4.0,
  );
  final recorder = ui.PictureRecorder();
  page.paint(ui.Canvas(recorder)..scale(scale));
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(
      (page.size.width * scale).round(),
      (page.size.height * scale).round(),
    );
  } finally {
    picture.dispose();
  }
}
