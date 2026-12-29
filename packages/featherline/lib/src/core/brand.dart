/// A theme's colours worked out from one brand colour.
///
/// Plain numbers in and out, so the same steps can be followed outside
/// Dart: Preen, the theme designer, does them in a browser, and a shared
/// list of examples keeps the two in step. Change one and the other, and
/// the examples in `test/brand_vectors.json`, must change with it.
library;

import 'dart:math' as math;

import 'contrast.dart';

/// The colours of a theme, each as 0xAARRGGBB.
// ignore: public_member_api_docs
class const BrandTheme({
  // ignore: public_member_api_docs
  required final int background,
  // ignore: public_member_api_docs
  required final int surface,
  // ignore: public_member_api_docs
  required final int text,
  // ignore: public_member_api_docs
  required final int muted,
  // ignore: public_member_api_docs
  required final int primary,
  // ignore: public_member_api_docs
  required final int onPrimary,
  // ignore: public_member_api_docs
  required final int danger,
  // ignore: public_member_api_docs
  required final int border,
  // ignore: public_member_api_docs
  required final int success,
  // ignore: public_member_api_docs
  required final int warning,
});

/// The green a theme gets for what went well when it names none: a dark
/// one on a light [page], a light one on a dark page, whichever reads
/// better there.
int successFor(int page) => _better(0xFF176F3A, 0xFF7EE2A8, page);

/// The amber a theme gets for what needs care when it names none, chosen
/// like [successFor].
int warningFor(int page) => _better(0xFF8A5A00, 0xFFFFD479, page);

int _better(int onLight, int onDark, int page) =>
    contrastRatio(onLight, page) >= contrastRatio(onDark, page) ? onLight : onDark;

/// The hue (0 to 360), saturation and lightness (0 to 100) of [argb].
(double, double, double) hslOf(int argb) {
  final double r = ((argb >> 16) & 0xFF) / 255;
  final double g = ((argb >> 8) & 0xFF) / 255;
  final double b = (argb & 0xFF) / 255;
  final double most = math.max(r, math.max(g, b));
  final double least = math.min(r, math.min(g, b));
  final double lightness = (most + least) / 2;
  final double spread = most - least;
  if (spread == 0) {
    return (0, 0, lightness * 100);
  }
  final double saturation = spread / (1 - (2 * lightness - 1).abs());
  double hue;
  if (most == r) {
    hue = ((g - b) / spread) % 6;
  } else if (most == g) {
    hue = (b - r) / spread + 2;
  } else {
    hue = (r - g) / spread + 4;
  }
  return (hue * 60, saturation * 100, lightness * 100);
}

/// The opaque colour with [hue] (0 to 360), [saturation] and [lightness]
/// (0 to 100), as 0xAARRGGBB.
int hsl(double hue, double saturation, double lightness) {
  final double s = saturation / 100;
  final double l = lightness / 100;
  final double chroma = (1 - (2 * l - 1).abs()) * s;
  final double sector = (hue % 360) / 60;
  final double second = chroma * (1 - (sector % 2 - 1).abs());
  final (double r, double g, double b) = switch (sector.floor()) {
    0 => (chroma, second, 0.0),
    1 => (second, chroma, 0.0),
    2 => (0.0, chroma, second),
    3 => (0.0, second, chroma),
    4 => (second, 0.0, chroma),
    _ => (chroma, 0.0, second),
  };
  final double lift = l - chroma / 2;
  int part(double value) => ((value + lift) * 255).round().clamp(0, 255);
  return 0xFF000000 | (part(r) << 16) | (part(g) << 8) | part(b);
}

/// The first lightness from [from], stepping by [step] while it stays
/// within 0 to 100, at which the colour reads on [against] with the
/// contrast text needs. The last one tried when none does.
int _readable(double hue, double saturation, int from, int step, int against) {
  var lightness = from;
  while (lightness >= 0 && lightness <= 100) {
    if (contrastRatio(hsl(hue, saturation, lightness.toDouble()), against) >= minimumTextContrast) {
      return hsl(hue, saturation, lightness.toDouble());
    }
    lightness += step;
  }
  return hsl(hue, saturation, (lightness - step).toDouble());
}

/// The theme for the brand colour [brand], an 0xAARRGGBB: light, or with
/// [dark] dark.
BrandTheme brandTheme(int brand, {bool dark = false}) {
  final (double hue, double saturation, double lightness) = hslOf(brand);
  // The page and what lies on it carry a trace of the brand, no more.
  final double trace = math.min(saturation, 16);
  if (!dark) {
    const int background = 0xFFFFFFFF;
    final int surface = hsl(hue, trace, 96);
    // The brand as given if it reads on the page; otherwise as much darker
    // as it takes.
    final int given = 0xFF000000 | (brand & 0xFFFFFF);
    final int primary = contrastRatio(given, background) >= minimumTextContrast
        ? given
        : _readable(hue, saturation, lightness.round(), -1, background);
    const int white = 0xFFFFFFFF;
    final int ink = hsl(hue, math.min(saturation, 40), 10);
    return BrandTheme(
      background: background,
      surface: surface,
      text: hsl(hue, trace, 10),
      // Read on the surface, which is the darker of the two it lies on.
      muted: _readable(hue, math.min(saturation, 10), 42, -1, surface),
      primary: primary,
      onPrimary: contrastRatio(white, primary) >= contrastRatio(ink, primary) ? white : ink,
      danger: 0xFFB3261E,
      border: hsl(hue, trace, 85),
      success: successFor(background),
      warning: warningFor(background),
    );
  }
  final int background = hsl(hue, trace, 7);
  final int surface = hsl(hue, trace, 12);
  // On a dark page a brand wants to be light: as given when it already is
  // (70 or more) and reads, otherwise from 70 up until it reads.
  final int given = 0xFF000000 | (brand & 0xFFFFFF);
  final int primary = lightness >= 70 && contrastRatio(given, background) >= minimumTextContrast
      ? given
      : _readable(hue, saturation, math.max(lightness.round(), 70), 1, background);
  // Dark writing on the brand, as much darker as it takes: black reads on
  // anything that reads on the dark page.
  final int ink = _readable(hue, math.min(saturation, 40), 10, -1, primary);
  const int white = 0xFFFFFFFF;
  return BrandTheme(
    background: background,
    surface: surface,
    text: hsl(hue, trace, 95),
    // Read on the surface, which is the lighter of the two it lies on.
    muted: _readable(hue, math.min(saturation, 10), 66, 1, surface),
    primary: primary,
    onPrimary: contrastRatio(ink, primary) >= contrastRatio(white, primary) ? ink : white,
    danger: 0xFFFFB4AB,
    border: hsl(hue, trace, 26),
    success: successFor(background),
    warning: warningFor(background),
  );
}
