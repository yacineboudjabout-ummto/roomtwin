import 'dart:io';

import 'package:room_scanner/room_scanner.dart';
import 'package:roomtwin_core/roomtwin_core.dart';

/// The compass of an Android phone.
class PhoneCompass implements Compass {
  final _host = CompassHostApi();

  @override
  Stream<double> readings({double? latitude, double? longitude}) =>
      Platform.isAndroid
      ? _host.readings(latitude, longitude)
      : const Stream.empty();
}
