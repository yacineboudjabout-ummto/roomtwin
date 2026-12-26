import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Amounts of light, usually from 0 to 1.
typedef LinearRgb = ({double red, double green, double blue});

/// Screen colours are gamma-encoded, but light adds up in linear values.
extension LinearColorValues on Color {
  LinearRgb get linear =>
      (red: _linear(r), green: _linear(g), blue: _linear(b));
}

double _linear(double c) =>
    c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
