/// Saves a picture of every example of every screen, so that a screen can
/// be looked at without a device or a simulator: by a person reviewing a
/// change, or by an agent that has just built one.
///
/// Add a test file to the app:
///
/// ```dart
/// // test/pictures_test.dart
/// import 'package:featherline_check/pictures.dart';
/// import 'package:my_app/main.dart';
///
/// void main() => pictureScreens(allScreens);
/// ```
///
/// and run it with `flutter test test/pictures_test.dart`. The pictures go
/// to `build/pictures`, with an `index.html` that shows them all.
///
/// They are drawn by the test engine, not by a phone: the type is Roboto
/// from the Flutter SDK unless the app's tokens name a family of its own,
/// pictures from the web are missing, and there is no status bar. What is
/// where, in what colours and how it wraps, is as on a device.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:featherline/featherline.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show GlobalKey, RepaintBoundary, Size;
import 'package:flutter_test/flutter_test.dart';

import 'featherline_check.dart' show CheckSize;

/// The line prefix that carries the summary in the test output.
const String picturesMarker = 'FEATHERLINE_PICTURES ';

/// The size pictures are taken at unless others are given: a current phone.
const CheckSize picturePhone = CheckSize('phone', 390, 844);

/// Registers one test per example of every screen in [screens], each of
/// which saves a picture of it into the folder [into].
///
/// By default each example is drawn once: on a phone, in the light theme,
/// in the language in effect. Give [dark], more [sizes] or [locales] for
/// more pictures of each.
void pictureScreens(
  List<Screen> screens, {
  String into = 'build/pictures',
  List<CheckSize> sizes = const <CheckSize>[picturePhone],
  Tokens light = Tokens.light,
  Tokens? dark,
  List<String> locales = const <String>[],
  double scale = 2,
}) {
  final List<Map<String, Object?>> saved = <Map<String, Object?>>[];
  final List<(String, Tokens)> themes = <(String, Tokens)>[('light', light), if (dark != null) ('dark', dark)];
  final List<String?> languages = locales.isEmpty ? const <String?>[null] : locales;
  String? family;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    family = await _loadFonts();
    final Directory folder = Directory(into);
    if (folder.existsSync()) {
      folder.deleteSync(recursive: true);
    }
    folder.createSync(recursive: true);
  });

  tearDownAll(() {
    File('$into/pictures.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(saved));
    File('$into/index.html').writeAsStringSync(_gallery(saved));
    // ignore: avoid_print
    print('$picturesMarker${jsonEncode(<String, Object?>{'count': saved.length, 'folder': into})}');
  });

  group('featherline pictures', () {
    for (final Screen screen in screens) {
      for (final Example example in screen.effectiveExamples) {
        for (final String? locale in languages) {
          for (final CheckSize size in sizes) {
            for (final (String themeName, Tokens tokens) in themes) {
              final String name = <String>[
                _slug(screen.path),
                _slug(example.name),
                if (sizes.length > 1) size.name,
                if (themes.length > 1) themeName,
                ?locale,
              ].join('__');
              testWidgets('${screen.path} [${example.name}] ${size.name} $themeName'
                  '${locale == null ? '' : ' $locale'}', (WidgetTester tester) async {
                tester.view.devicePixelRatio = scale;
                tester.view.physicalSize = Size(size.width * scale, size.height * scale);
                tester.view.displayFeatures = size.displayFeatures;
                addTearDown(tester.view.reset);
                // Tests draw shadows as solid blocks unless told otherwise.
                debugDisableShadows = false;

                final Journal journal = openJournal();
                if (locale != null) {
                  setLocale(locale);
                }
                for (final Override override in example.overrides) {
                  override.apply();
                }
                final GlobalKey frame = GlobalKey();
                try {
                  final Tokens shown = tokens.fontFamily == null && family != null
                      ? tokens.copyWith(fontFamily: family)
                      : tokens;
                  await tester.pumpWidget(
                    RepaintBoundary(
                      key: frame,
                      child: Preview(tokens: shown, child: screen.preview(example)),
                    ),
                  );
                  await tester.pump(const Duration(milliseconds: 300));
                  for (var i = 0; i < 5 && tester.binding.transientCallbackCount > 0; i++) {
                    await tester.pump(const Duration(milliseconds: 100));
                  }
                  // An example that throws still gets a picture, of whatever
                  // it managed to draw; the check reports the fault itself.
                  tester.takeException();

                  final RenderRepaintBoundary boundary = tester.renderObject(find.byKey(frame));
                  final Uint8List? png = await tester.runAsync<Uint8List?>(() async {
                    final ui.Image image = await boundary.toImage(pixelRatio: scale);
                    final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
                    image.dispose();
                    return data?.buffer.asUint8List();
                  });
                  if (png != null) {
                    File('$into/$name.png').writeAsBytesSync(png);
                    saved.add(<String, Object?>{
                      'file': '$name.png',
                      'screen': screen.path,
                      'example': example.name,
                      'size': size.name,
                      'theme': themeName,
                      'locale': ?locale,
                    });
                  }
                } finally {
                  debugDisableShadows = true;
                  await tester.pumpWidget(const SizedBox.shrink());
                  for (final Override override in example.overrides.reversed) {
                    override.restore();
                  }
                  journal.rollback();
                }
              });
            }
          }
        }
      }
    }
  });
}

/// A name safe for a file: `/repos/:owner/:repo` becomes `repos-owner-repo`.
String _slug(String text) {
  final String slug = text.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.isEmpty ? 'home' : slug;
}

/// Loads the fonts the app declares, and Roboto from the Flutter SDK for
/// text. Returns the family to use for text, or null when none was found
/// (text is then drawn as boxes, as in any widget test).
Future<String?> _loadFonts() async {
  // The app's own fonts, and those of its packages (icons, for one).
  try {
    final List<Object?> manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<Object?>;
    for (final Object? entry in manifest) {
      final Map<String, Object?> declared = entry! as Map<String, Object?>;
      final FontLoader loader = FontLoader(declared['family']! as String);
      for (final Object? font in declared['fonts']! as List<Object?>) {
        loader.addFont(rootBundle.load((font! as Map<String, Object?>)['asset']! as String));
      }
      await loader.load();
    }
  } on Object {
    // No fonts declared.
  }
  final String? sdk = Platform.environment['FLUTTER_ROOT'];
  if (sdk == null) {
    return null;
  }
  final Directory fonts = Directory('$sdk/bin/cache/artifacts/material_fonts');
  if (!fonts.existsSync()) {
    return null;
  }
  final List<File> roboto = <File>[
    for (final String weight in <String>['Regular', 'Medium', 'Bold', 'Italic'])
      if (File('${fonts.path}/Roboto-$weight.ttf') case final File file when file.existsSync()) file,
  ];
  if (roboto.isEmpty) {
    return null;
  }
  // Under its own name for text, and under the names code is drawn in, so
  // that code is readable too.
  for (final String name in <String>['Roboto', 'Menlo']) {
    final FontLoader loader = FontLoader(name);
    for (final File file in roboto) {
      loader.addFont(file.readAsBytes().then((Uint8List bytes) => ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
  return 'Roboto';
}

String _gallery(List<Map<String, Object?>> saved) {
  String safe(Object? text) => const HtmlEscape().convert('$text');
  final StringBuffer out = StringBuffer()
    ..writeln('<!DOCTYPE html><meta charset="utf-8"><title>Screens</title>')
    ..writeln(
      '<style>body{font:14px system-ui;margin:24px;background:#f4f4f5;color:#18181b}'
      'h2{margin:32px 0 12px}.row{display:flex;flex-wrap:wrap;gap:16px}'
      'figure{margin:0}img{width:260px;border:1px solid #d4d4d8;border-radius:12px;display:block;background:#fff}'
      'figcaption{margin-top:6px;color:#52525b}</style>',
    )
    ..writeln('<h1>${saved.length} pictures</h1>');
  String? screen;
  for (final Map<String, Object?> picture in saved) {
    if (picture['screen'] != screen) {
      if (screen != null) {
        out.writeln('</div>');
      }
      screen = picture['screen']! as String;
      out.writeln('<h2>${safe(screen)}</h2><div class="row">');
    }
    final String caption = <Object?>[
      picture['example'],
      if (picture['theme'] != 'light') picture['theme'],
      ?picture['locale'],
    ].join(' · ');
    out.writeln(
      '<figure><a href="${safe(picture['file'])}"><img loading="lazy" src="${safe(picture['file'])}" '
      'alt="${safe(caption)}"></a><figcaption>${safe(caption)}</figcaption></figure>',
    );
  }
  if (screen != null) {
    out.writeln('</div>');
  }
  return out.toString();
}
