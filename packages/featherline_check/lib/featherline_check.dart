/// The Featherline check tool: renders every example of every screen and reports
/// what is wrong as JSON, so a person or an agent can fix it and run again.
///
/// Put this in `test/check_test.dart` and run `flutter test`:
///
/// ```dart
/// import 'package:featherline_check/featherline_check.dart';
/// import 'package:my_app/main.dart';
///
/// void main() => checkScreens([todoList, todoDetail]);
/// ```
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show DisplayFeature;

import 'package:featherline/featherline.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart'
    show
        Align,
        Alignment,
        EdgeInsets,
        EditableText,
        FocusHighlightStrategy,
        FocusManager,
        Offset,
        Padding,
        Scrollable,
        SingleChildScrollView,
        Size,
        SizedBox,
        Widget;
import 'package:flutter_test/flutter_test.dart';

/// A screen size to check, in logical pixels.
class CheckSize {
  /// A size called [name], [width] by [height] in logical pixels.
  const CheckSize(this.name, this.width, this.height, {this.fold, this.hinge = 0});

  /// Which way the screen is folded through its middle, or null for one
  /// that is not: a screen folded is checked as one held half open.
  final FoldWay? fold;

  /// How wide the hinge is, for two screens joined by one. Zero for a
  /// fold in one screen.
  final double hinge;

  /// What the size is called in reports.
  final String name;

  /// The width in logical pixels.
  final double width;

  /// The height in logical pixels.
  final double height;

  /// A small phone, 360 by 640.
  static const CheckSize phone = CheckSize('phone', 360, 640);

  /// A tablet held upright, 820 by 1180.
  static const CheckSize tablet = CheckSize('tablet', 820, 1180);

  /// A phone that opens like a book, held half open: 720 by 840, folded
  /// down the middle.
  static const CheckSize book = CheckSize('book', 720, 840, fold: FoldWay.down);

  /// A phone that folds across, stood half open on a table: 412 by 900.
  static const CheckSize tabletop = CheckSize('tabletop', 412, 900, fold: FoldWay.across);

  /// Two screens joined by a hinge 28 wide: 1108 by 720 in all.
  static const CheckSize twoScreens = CheckSize('two screens', 1108, 720, fold: FoldWay.down, hinge: 28);

  /// What the system would report for this size's fold: nothing when it
  /// has none.
  List<DisplayFeature> get displayFeatures {
    final FoldWay? way = fold;
    return <DisplayFeature>[if (way != null) Fold.middle(way, Size(width, height), width: hinge).feature];
  }
}

/// The line prefix that carries the JSON report in the test output.
const String checkMarker = 'FEATHERLINE_CHECK ';

Map<String, Object?> _problem(
  String kind,
  String message, {
  String? screen,
  String? example,
  String? size,
  String? theme,
}) => <String, Object?>{
  'kind': kind,
  'screen': ?screen,
  'example': ?example,
  'size': ?size,
  'theme': ?theme,
  'message': message,
};

/// Everything the tool checks about what is on screen now: whether it
/// threw or overflowed, and the accessibility guidelines. [contrast] is
/// left out where a control is dimmed on purpose, as while it is pressed.
Future<void> _inspect(
  WidgetTester tester,
  void Function(String kind, String message) report, {
  bool contrast = true,
}) async {
  final Object? thrown = tester.takeException();
  if (thrown != null) {
    final String text = thrown.toString();
    report(text.contains('overflowed') ? 'overflow' : 'exception', text);
  }
  final guidelines = <(String, AccessibilityGuideline)>[
    ('tap-target', androidTapTargetGuideline),
    ('label', labeledTapTargetGuideline),
    if (contrast) ('contrast', textContrastGuideline),
  ];
  for (final (String kind, AccessibilityGuideline guideline) in guidelines) {
    final Evaluation result = await guideline.evaluate(tester);
    if (!result.passed) {
      report(kind, result.reason ?? guideline.description);
    }
  }
}

/// Lets what is moving come to rest, so that a control is not judged
/// halfway through a fade. Gives up after half a second, because a spinner
/// never rests.
Future<void> _rest(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  for (var i = 0; i < 5 && tester.binding.transientCallbackCount > 0; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// What is wrong with one component, built by [build], at one [width],
/// text size and theme.
///
/// The component is looked at as it rests and then in each state a person
/// can put it in: focused from the keyboard, under the pointer, and held
/// down. Each problem is a map with `kind` (`exception`, `overflow`,
/// `tap-target`, `label` or `contrast`), `state` (`rest`, `focused`,
/// `hovered` or `pressed`) and `message`. An empty list means nothing was
/// found.
///
/// The component gets [width] to lay out in and may be as tall as it
/// likes. Whatever it changes is undone afterwards. [checkComponents] calls
/// this for every combination; call it yourself to assert on one.
Future<List<Map<String, Object?>>> componentProblems(
  WidgetTester tester,
  Widget Function() build, {
  double width = 360,
  double textScale = 1,
  Tokens tokens = Tokens.light,
}) async {
  final found = <Map<String, Object?>>[];
  var state = 'rest';
  void report(String kind, String message) =>
      found.add(<String, Object?>{'kind': kind, 'state': state, 'message': message});

  final SemanticsHandle semantics = tester.ensureSemantics();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  final FocusHighlightStrategy strategy = FocusManager.instance.highlightStrategy;
  // The focus ring shows only once the keyboard is in use.
  FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
  final Journal journal = openJournal();
  try {
    Widget content;
    try {
      content = build();
    } catch (error) {
      report('exception', '$error');
      content = const SizedBox.shrink();
    }
    await tester.pumpWidget(
      Preview(
        tokens: tokens,
        textScale: textScale,
        child: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: Padding(padding: const EdgeInsets.all(16), child: content),
          ),
        ),
      ),
    );
    await _rest(tester);
    await _inspect(tester, report);

    final Finder controls = find.byType(Pressable);
    final int count = controls.evaluate().length;
    if (count > 0) {
      // Focused: Tab reaches each control in turn.
      state = 'focused';
      for (var i = 0; i < count; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await _rest(tester);
        await _inspect(tester, report);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await _rest(tester);

      for (var i = 0; i < count; i++) {
        final Offset middle = tester.getCenter(controls.at(i));

        state = 'hovered';
        final TestGesture mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(middle);
        await _rest(tester);
        await _inspect(tester, report);
        await mouse.removePointer();

        // Held down, and let go without it counting as a tap, so nothing
        // the control does is set off. A pressed control is dimmed on
        // purpose, so its contrast is not judged.
        state = 'pressed';
        final TestGesture finger = await tester.startGesture(middle);
        await _rest(tester);
        await _inspect(tester, report, contrast: false);
        await finger.cancel();
        await _rest(tester);
      }
    }
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    journal.rollback();
    FocusManager.instance.highlightStrategy = strategy;
    tester.view.reset();
    semantics.dispose();
  }
  return found;
}

/// Registers one test per component, width, text size and theme, for
/// components of your own.
///
/// ```dart
/// void main() {
///   checkComponents({
///     'Chip': () => Chip('Honey', onTap: () {}),
///     'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
///     'Chip, switched off': () => const Chip('Honey', onTap: null),
///   });
/// }
/// ```
///
/// Each entry is one way the component can look, under a name for the
/// report. Every one is checked as [componentProblems] describes: at rest,
/// focused, under the pointer and held down, at each of [widths] and
/// [textScales], in [light] and [dark].
///
/// The report is printed on one line starting with [checkMarker], like the
/// one from [checkScreens], with `components` in place of `screens`, and
/// each problem names its `component`, `width`, `textScale`, `theme` and
/// `state`. When [reportPath] is set it is written to that file too.
void checkComponents(
  Map<String, Widget Function()> components, {
  List<double> widths = const <double>[320, 600],
  List<double> textScales = const <double>[1, 1.5],
  Tokens light = Tokens.light,
  Tokens dark = Tokens.dark,
  String? reportPath = 'build/featherline_components.json',
}) {
  final problems = <Map<String, Object?>>[];
  var cases = 0;
  final themes = <(String, Tokens)>[('light', light), ('dark', dark)];

  tearDownAll(() {
    final report = <String, Object?>{
      'ok': problems.isEmpty,
      'components': components.length,
      'cases': cases,
      'problems': problems,
    };
    // ignore: avoid_print
    print('$checkMarker${jsonEncode(report)}');
    if (reportPath != null) {
      File(reportPath)
        ..createSync(recursive: true)
        ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    }
  });

  group('featherline components', () {
    for (final MapEntry<String, Widget Function()> component in components.entries) {
      for (final double width in widths) {
        for (final double textScale in textScales) {
          for (final (String themeName, Tokens tokens) in themes) {
            testWidgets('${component.key} ${width.round()} wide, text x$textScale, $themeName', (
              WidgetTester tester,
            ) async {
              cases++;
              final List<Map<String, Object?>> found = <Map<String, Object?>>[
                for (final Map<String, Object?> problem in await componentProblems(
                  tester,
                  component.value,
                  width: width,
                  textScale: textScale,
                  tokens: tokens,
                ))
                  <String, Object?>{
                    'kind': problem['kind'],
                    'component': component.key,
                    'width': width,
                    'textScale': textScale,
                    'theme': themeName,
                    'state': problem['state'],
                    'message': problem['message'],
                  },
              ];
              problems.addAll(found);
              expect(
                found.map((Map<String, Object?> p) => '${p['kind']} while ${p['state']}: ${p['message']}').toList(),
                isEmpty,
              );
            });
          }
        }
      }
    }
  });
}

/// Registers one test per screen, example, size and theme.
///
/// Each case reports:
///
/// * `exception`: the screen threw while building or laying out
/// * `overflow`: content did not fit
/// * `tap-target`: something tappable is smaller than 48 by 48
/// * `label`: something tappable has no label for screen readers
/// * `contrast`: text is too close in colour to its background
/// * `tokens`: a colour pair in the design tokens fails contrast
/// * `no-examples`: a screen with an argument declares no example
/// * `hot-reload`: a screen's body is written inline, so hot reload cannot
///   update it
/// * `shape`: a value did not survive being written as JSON and read back
/// * `step`: a step of an example's walk-through could not be done, or what
///   it expected was not so
///
/// A problem found during a walk-through carries a `step` field naming the
/// step, such as `2: tap "Save"`.
///
/// Pass [locales] to run every case in each of those languages, which
/// catches text that no longer fits once translated. Problems then carry a
/// `locale` field. Walk-through steps run in the first language only.
///
/// The full report is printed on one line starting with [checkMarker] and,
/// when [reportPath] is set, written to that file.
void checkScreens(
  List<Screen> screens, {
  List<CheckSize> sizes = const <CheckSize>[CheckSize.phone, CheckSize.tablet],
  Tokens light = Tokens.light,
  Tokens dark = Tokens.dark,
  List<String> locales = const <String>[],
  List<ShapeSample> shapes = const <ShapeSample>[],
  String? reportPath = 'build/featherline_check.json',
}) {
  final problems = <Map<String, Object?>>[];
  var cases = 0;
  final themes = <(String, Tokens)>[('light', light), ('dark', dark)];
  // With no languages given, every case runs once in the language in effect.
  final List<String?> languages = locales.isEmpty ? const <String?>[null] : locales;

  tearDownAll(() {
    final report = <String, Object?>{
      'ok': problems.isEmpty,
      'screens': screens.length,
      'cases': cases,
      'problems': problems,
    };
    final String json = jsonEncode(report);
    // ignore: avoid_print
    print('$checkMarker$json');
    if (reportPath != null) {
      File(reportPath)
        ..createSync(recursive: true)
        ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(report));
    }
  });

  group('featherline check', () {
    test('design tokens', () {
      final found = <Map<String, Object?>>[
        for (final (String name, Tokens tokens) in themes)
          for (final String message in tokens.contrastProblems()) _problem('tokens', message, theme: name),
      ];
      problems.addAll(found);
      expect(found, isEmpty);
    });

    for (final ShapeSample sample in shapes) {
      test('shape of ${sample.name}', () {
        final String? message = sample.problem();
        if (message != null) {
          final Map<String, Object?> found = _problem('shape', '${sample.name}: $message');
          problems.add(found);
          fail(found['message']! as String);
        }
      });
    }

    for (final Screen screen in screens) {
      if (!screen.bodyIsNamed) {
        test('${screen.path} can be hot reloaded', () {
          final Map<String, Object?> inline = _problem(
            'hot-reload',
            'The body of this screen is written inline, so hot reload will not show edits to '
                'it. Move it to a named function and pass that: screen("${screen.path}", homeView).',
            screen: screen.path,
          );
          problems.add(inline);
          fail(inline['message']! as String);
        });
      }
    }

    for (final Screen screen in screens) {
      final List<Example> examples = screen.effectiveExamples;
      if (examples.isEmpty) {
        test('${screen.path} has examples', () {
          final Map<String, Object?> missing = _problem(
            'no-examples',
            'This screen takes an argument, so it needs at least one example '
                'with a value to open it with: example("name", [], value).',
            screen: screen.path,
          );
          problems.add(missing);
          fail(missing['message']! as String);
        });
        continue;
      }
      for (final Example example in examples) {
        for (final String? locale in languages) {
          // Walk-through steps name controls by their visible text, which is
          // written in one language, so they run in the first language only.
          final List<Step> steps = locale == languages.first ? example.steps : const <Step>[];
          for (final CheckSize size in sizes) {
            for (final (String themeName, Tokens tokens) in themes) {
              testWidgets('${screen.path} [${example.name}] ${size.name} $themeName'
                  '${locale == null ? '' : ' $locale'}', (WidgetTester tester) async {
                cases++;
                final found = <Map<String, Object?>>[];
                String? during;
                void report(String kind, String message) => found.add(<String, Object?>{
                  ..._problem(
                    kind,
                    message,
                    screen: screen.path,
                    example: example.name,
                    size: size.name,
                    theme: themeName,
                  ),
                  'locale': ?locale,
                  'step': ?during,
                });

                /// Lets what is moving come to rest, so that a control is
                /// not judged halfway through a fade: one that has just
                /// become enabled is still as faint as a disabled one for a
                /// moment. Gives up after half a second, because a spinner
                /// never rests.
                Future<void> rest() async {
                  for (var i = 0; i < 5 && tester.binding.transientCallbackCount > 0; i++) {
                    await tester.pump(const Duration(milliseconds: 100));
                  }
                }

                /// Everything the tool checks about what is on screen now.
                Future<void> inspect() => _inspect(tester, report);

                /// Scrolls so that [target] is in the middle of what scrolls.
                /// Brought only just into view, the text of a control sits
                /// at the very edge and the control around it is cut, which
                /// then reads as a tap target that is too small.
                Future<void> bringIntoView(Finder target) =>
                    Scrollable.ensureVisible(tester.element(target), alignment: 0.5);

                /// Performs one step. Returns false when it could not be done,
                /// which ends the walk-through for this case.
                Future<bool> perform(Step step) async {
                  switch (step) {
                    case TapStep(:final String target):
                      Finder control = find.text(target);
                      if (control.evaluate().isEmpty) {
                        control = find.byWidgetPredicate((Widget w) => w is Check && w.label == target);
                      }
                      if (control.evaluate().isEmpty) {
                        // A control without text of its own, such as the Back
                        // arrow, is found by the name a screen reader says.
                        control = find.byWidgetPredicate((Widget w) => w is Pressable && w.label == target);
                      }
                      if (control.evaluate().isEmpty) {
                        report('step', 'Nothing on screen shows "$target" to tap.');
                        return false;
                      }
                      await bringIntoView(control.first);
                      await tester.pump();
                      await tester.tap(control.first, warnIfMissed: false);
                    case EnterStep(:final String field, :final String text):
                      final Finder input = find.descendant(
                        of: find.byWidgetPredicate((Widget w) => w is Input && w.label == field),
                        matching: find.byType(EditableText),
                      );
                      if (input.evaluate().isEmpty) {
                        report('step', 'No input labelled "$field" is on screen.');
                        return false;
                      }
                      await bringIntoView(input.first);
                      await tester.pump();
                      await tester.enterText(input.first, text);
                    case SeeStep(:final String text):
                      if (find.textContaining(text).evaluate().isEmpty) {
                        report('step', 'Expected to see "$text", but it is not on screen.');
                      }
                    case GoneStep(:final String text):
                      if (find.textContaining(text).evaluate().isNotEmpty) {
                        report('step', 'Expected "$text" to be gone, but it is on screen.');
                      }
                  }
                  await tester.pump();
                  await tester.pump(const Duration(milliseconds: 500));
                  await rest();
                  return true;
                }

                final SemanticsHandle semantics = tester.ensureSemantics();
                tester.view.devicePixelRatio = 1;
                tester.view.physicalSize = Size(size.width, size.height);
                tester.view.displayFeatures = size.displayFeatures;
                addTearDown(tester.view.reset);

                // Whatever this case changes, by override, typing, tapping or
                // loading, is undone at the end, so cases cannot affect each
                // other.
                final Journal journal = openJournal();
                if (locale != null) {
                  setLocale(locale);
                }
                for (final Override override in example.overrides) {
                  override.apply();
                }
                try {
                  Widget content;
                  try {
                    content = screen.preview(example);
                  } catch (error) {
                    report('exception', '$error');
                    content = const SizedBox.shrink();
                  }
                  await tester.pumpWidget(Preview(tokens: tokens, child: content));
                  await tester.pump(const Duration(milliseconds: 300));
                  await rest();
                  await inspect();

                  for (var i = 0; i < steps.length; i++) {
                    final Step step = steps[i];
                    during = '${i + 1}: ${step.description}';
                    if (!await perform(step)) {
                      break;
                    }
                    await inspect();
                  }
                } finally {
                  // Take the screen down before the real values come back, so
                  // that restoring them cannot start a real fetch.
                  await tester.pumpWidget(const SizedBox.shrink());
                  for (final Override override in example.overrides.reversed) {
                    override.restore();
                  }
                  journal.rollback();
                  semantics.dispose();
                }

                problems.addAll(found);
                expect(
                  found
                      .map(
                        (Map<String, Object?> p) =>
                            '${p['kind']}${p['step'] == null ? '' : ' at step ${p['step']}'}: '
                            '${p['message']}',
                      )
                      .toList(),
                  isEmpty,
                );
              });
            }
          }
        }
      }
    }
  });
}
