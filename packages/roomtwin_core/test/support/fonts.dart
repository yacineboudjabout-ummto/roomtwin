import 'dart:io';

import 'package:flutter/services.dart';

/// Tests draw boxes instead of letters without this.
Future<void> loadAppFont() =>
    (FontLoader('packages/roomtwin_core/Cairo')..addFont(
          File('assets/fonts/Cairo.ttf')
              .readAsBytes()
              .then(ByteData.sublistView),
        ))
        .load();
