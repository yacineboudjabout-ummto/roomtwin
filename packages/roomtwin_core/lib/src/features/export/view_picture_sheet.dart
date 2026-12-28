import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../theme/tokens.dart';
import '../../widgets/form_sheet.dart';
import 'file_actions.dart';
import 'room_files.dart';

/// Shows a picture of the 3D view, to be saved or shared. Disposes of [image]
/// when it closes.
Future<void> showViewPictureSheet(
  BuildContext context, {
  required ui.Image image,
  required String room,
}) async {
  final l10n = AppLocalizations.of(context);
  try {
    await showFormSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.saveView, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Gap.l),
          Semantics(
            image: true,
            label: l10n.sceneDescription,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.4,
              ),
              child: RawImage(image: image, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: Gap.l),
          FileActions(make: () => pictureFile(room, image.clone())),
        ],
      ),
    );
  } finally {
    image.dispose();
  }
}
