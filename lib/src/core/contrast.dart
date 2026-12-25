/// Colour contrast maths (WCAG 2). Pure Dart: no Flutter imports.
library;

import 'dart:math' as math;

double _channel(int value) {
  final double c = value / 255.0;
  return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

/// Relative luminance of a 0xAARRGGBB colour. Alpha is ignored.
double luminance(int argb) {
  final int r = (argb >> 16) & 0xFF;
  final int g = (argb >> 8) & 0xFF;
  final int b = argb & 0xFF;
  return 0.2126 * _channel(r) + 0.7152 * _channel(g) + 0.0722 * _channel(b);
}

/// Contrast ratio between two 0xAARRGGBB colours, from 1 (none) to 21.
double contrastRatio(int a, int b) {
  final double la = luminance(a);
  final double lb = luminance(b);
  final double lighter = math.max(la, lb);
  final double darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

/// The minimum ratio for normal-size text under WCAG AA.
const double minimumTextContrast = 4.5;
