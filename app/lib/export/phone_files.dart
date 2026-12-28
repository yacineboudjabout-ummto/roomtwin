import 'dart:ui';

import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:roomtwin_core/roomtwin_core.dart';
import 'package:share_plus/share_plus.dart';

/// The save window and the share sheet of the phone. Neither needs permission
/// to read or write the user's other files.
class PhoneFiles implements FileOutlet {
  @override
  Future<bool> save(RoomFile file) async {
    final place = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(
        data: file.bytes,
        fileName: file.name,
        mimeTypesFilter: [file.mimeType],
      ),
    );
    return place != null;
  }

  @override
  Future<void> share(RoomFile file, {required Rect from}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(file.bytes, mimeType: file.mimeType)],
        fileNameOverrides: [file.name],
        sharePositionOrigin: from,
      ),
    );
  }
}
