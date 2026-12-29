import 'dart:convert';
import 'dart:io';

import 'package:featherline/src/core/brand.dart';
import 'package:featherline/src/core/contrast.dart';
import 'package:flutter_test/flutter_test.dart';

/// The pairs text is written with, as `Tokens.contrastProblems` checks them.
List<String> problems(BrandTheme t) {
  final pairs = <(String, int, int)>[
    ('text on background', t.text, t.background),
    ('text on surface', t.text, t.surface),
    ('muted on background', t.muted, t.background),
    ('muted on surface', t.muted, t.surface),
    ('onPrimary on primary', t.onPrimary, t.primary),
    ('primary on background', t.primary, t.background),
    ('danger on background', t.danger, t.background),
    ('success on background', t.success, t.background),
    ('warning on background', t.warning, t.background),
  ];
  return [
    for (final (String name, int a, int b) in pairs)
      if (contrastRatio(a, b) < minimumTextContrast) '$name: ${contrastRatio(a, b).toStringAsFixed(2)}',
  ];
}

String hex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Map<String, String> written(BrandTheme t) => {
  'background': hex(t.background),
  'surface': hex(t.surface),
  'text': hex(t.text),
  'muted': hex(t.muted),
  'primary': hex(t.primary),
  'onPrimary': hex(t.onPrimary),
  'danger': hex(t.danger),
  'border': hex(t.border),
  'success': hex(t.success),
  'warning': hex(t.warning),
};

/// The brands the examples cover: the corners, greys, and a spread of hues
/// at several strengths.
List<int> exampleBrands() => [
  0xFF000000, 0xFFFFFFFF, 0xFF808080, 0xFF2456E6, 0xFF7A3EF0, 0xFFFFE600, 0xFF00FF00, 0xFFFF0000, //
  for (var hue = 0; hue < 360; hue += 30)
    for (final (double s, double l) in const [(100.0, 50.0), (60.0, 35.0), (40.0, 75.0), (90.0, 90.0), (15.0, 20.0)])
      hsl(hue.toDouble(), s, l),
];

void main() {
  test('hsl and back agree', () {
    for (final int colour in [0xFF2456E6, 0xFFFF0000, 0xFF00FF00, 0xFF0000FF, 0xFF808080, 0xFFFFE600, 0xFF123456]) {
      final (double h, double s, double l) = hslOf(colour);
      expect(hex(hsl(h, s, l)), hex(colour));
    }
    expect(hslOf(0xFFFF0000), (0.0, 100.0, 50.0));
    expect(hex(hsl(240, 100, 50)), '#0000ff');
  });

  test('every brand, light and dark, gives a theme that passes contrast', () {
    var tried = 0;
    for (var r = 0; r <= 255; r += 17) {
      for (var g = 0; g <= 255; g += 17) {
        for (var b = 0; b <= 255; b += 17) {
          final int brand = 0xFF000000 | (r << 16) | (g << 8) | b;
          for (final dark in [false, true]) {
            expect(problems(brandTheme(brand, dark: dark)), isEmpty, reason: '${hex(brand)} dark: $dark');
            tried++;
          }
        }
      }
    }
    expect(tried, 16 * 16 * 16 * 2);
  });

  test('a brand that reads on white is kept as given', () {
    expect(hex(brandTheme(0xFF2456E6).primary), '#2456e6');
    expect(hex(brandTheme(0xFF7A3EF0).primary), '#7a3ef0');
  });

  test('a brand too light for white is darkened, keeping its hue', () {
    final BrandTheme yellow = brandTheme(0xFFFFE600);
    expect(hex(yellow.primary), isNot('#ffe600'));
    expect((hslOf(yellow.primary).$1 - hslOf(0xFFFFE600).$1).abs(), lessThan(2));
    expect(contrastRatio(yellow.primary, yellow.background), greaterThanOrEqualTo(4.5));
  });

  test('the dark theme has a dark page and a brand light enough to read', () {
    final BrandTheme dark = brandTheme(0xFF2456E6, dark: true);
    expect(hslOf(dark.background).$3, lessThan(10));
    expect(hslOf(dark.primary).$3, greaterThanOrEqualTo(69.5));
  });

  test('a grey brand gives a grey theme', () {
    final BrandTheme grey = brandTheme(0xFF808080);
    expect(hslOf(grey.surface).$2, 0);
    expect(hslOf(grey.text).$2, 0);
  });

  // Preen follows the same steps in a browser. This file is what both are
  // held to: this test for Dart, and Preen's own test for the browser.
  test('the examples shared with Preen are what these steps give', () {
    final file = File(
      File('test/brand_vectors.json').parent.existsSync()
          ? 'test/brand_vectors.json'
          : 'packages/featherline/test/brand_vectors.json',
    );
    final made = <String, Object?>{
      for (final int brand in exampleBrands())
        hex(brand): {'light': written(brandTheme(brand)), 'dark': written(brandTheme(brand, dark: true))},
    };
    final String text = '${const JsonEncoder.withIndent(' ').convert(made)}\n';
    if (Platform.environment['UPDATE_BRAND_VECTORS'] == '1') {
      file.writeAsStringSync(text);
    }
    expect(file.existsSync(), true, reason: 'Run once with UPDATE_BRAND_VECTORS=1 to write the examples.');
    expect(jsonDecode(file.readAsStringSync()), made);
  });
}
