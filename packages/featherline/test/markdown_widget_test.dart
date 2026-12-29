import 'dart:ui' show CheckedState;

import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

const String sample = '''
## What changed

Adds **`api`** and a [stand-in](https://x.dev/stub) for it.

- one
- [x] done
- [ ] not yet
  1. inner

> A quote with `code`.

```dart
final github = api('https://api.github.com', headers: () => {'Accept': 'application/vnd.github+json'});
```

| Name | Lines before | Lines after |
|---|--:|--:|
| client | 165 | 58 |

---

Thanks ~~a lot~~!
''';

Future<void> show(WidgetTester tester, Widget child, {double width = 390}) async {
  tester.view.physicalSize = fl.Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Preview(
      tokens: Tokens.light,
      child: fl.SingleChildScrollView(
        child: fl.Padding(padding: const fl.EdgeInsets.all(16), child: child),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('highlighting', highlighting);

  testWidgets('shows every kind of block without marks left over', (WidgetTester tester) async {
    await show(tester, const Markdown(sample));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('What changed', findRichText: true), findsOneWidget);
    expect(find.textContaining('**', findRichText: true), findsNothing);
    expect(find.textContaining('```', findRichText: true), findsNothing);
    expect(find.textContaining('[x]', findRichText: true), findsNothing);
    expect(find.textContaining('final github = api(', findRichText: true), findsOneWidget);
    expect(find.textContaining('165', findRichText: true), findsOneWidget);
  });

  testWidgets('wide code and tables scroll instead of overflowing a narrow phone', (WidgetTester tester) async {
    await show(tester, const Markdown(sample), width: 320);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text does not overflow either', (WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(tester, const Markdown(sample), width: 320);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a link calls onLink with its address', (WidgetTester tester) async {
    final List<String> opened = <String>[];
    await show(tester, Markdown(sample, onLink: opened.add));
    await tester.tapOnText(find.textRange.ofSubstring('stand-in'));
    expect(opened, <String>['https://x.dev/stub']);
  });

  testWidgets('a link is announced as a link, a heading as a heading, a task as ticked or not', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await show(tester, Markdown(sample, onLink: (_) {}));
    expect(tester.getSemantics(find.textContaining('What changed', findRichText: true)), isSemantics(isHeader: true));
    expect(find.semantics.byPredicate((node) => node.flagsCollection.isLink), findsOne);
    expect(find.semantics.byPredicate((node) => node.flagsCollection.isChecked == CheckedState.isTrue), findsOne);
    expect(find.semantics.byPredicate((node) => node.flagsCollection.isChecked == CheckedState.isFalse), findsOne);
    await tester.pumpWidget(const SizedBox.shrink());
    semantics.dispose();
  });

  testWidgets('new text replaces the old', (WidgetTester tester) async {
    final Cell<String> text = state('first *one*');
    await show(tester, Watch(() => Markdown(text())));
    expect(find.textContaining('first one', findRichText: true), findsOneWidget);
    text.set('second **two**');
    await tester.pump();
    expect(find.textContaining('second two', findRichText: true), findsOneWidget);
    expect(find.textContaining('first', findRichText: true), findsNothing);
  });

  testWidgets('a picture that cannot be loaded is named by its description', (WidgetTester tester) async {
    await show(tester, const Markdown('![a chart of lines](https://x.dev/chart.png)'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('a chart of lines', findRichText: true), findsOneWidget);
  });

  testWidgets('empty text takes no room', (WidgetTester tester) async {
    await show(tester, const Markdown(''));
    expect(tester.getSize(find.byType(Markdown)).height, 0);
  });
}

/// The colours the code block containing [text] is written in, by what is
/// written in each.
Map<String, fl.Color?> codeColours(WidgetTester tester, String text) {
  final fl.RichText block = tester.widget<fl.RichText>(
    find.byWidgetPredicate((fl.Widget w) => w is fl.RichText && w.text.toPlainText().contains(text)),
  );
  final Map<String, fl.Color?> colours = <String, fl.Color?>{};
  block.text.visitChildren((fl.InlineSpan span) {
    if (span is fl.TextSpan && span.text != null) {
      colours[span.text!] = span.style?.color;
    }
    return true;
  });
  return colours;
}

void highlighting() {
  const String code = '```dart\nfinal count = state(0); // a value\nprint("hi");\n```';

  testWidgets('code in a language it knows is written in the theme\'s colours', (WidgetTester tester) async {
    await show(tester, const Markdown(code));
    final Map<String, fl.Color?> colours = codeColours(tester, 'final count');
    expect(colours['final'], Tokens.light.primary);
    expect(colours['0'], Tokens.light.warning);
    expect(colours['"hi"'], Tokens.light.success);
    expect(colours['// a value'], Tokens.light.muted);
    // What is copied is the code as written.
    expect(find.textContaining('final count = state(0); // a value\nprint("hi");', findRichText: true), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('it can be read in the dark theme too', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Preview(
        tokens: Tokens.dark,
        child: fl.Padding(padding: fl.EdgeInsets.all(16), child: Markdown(code)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(codeColours(tester, 'final count')['final'], Tokens.dark.primary);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('a colour that cannot be read on the block is not used', (WidgetTester tester) async {
    await tester.pumpWidget(
      Preview(
        // A primary that reads on white only just, and not on the block.
        tokens: Tokens.light.copyWith(primary: const fl.Color(0xFF767676), success: const fl.Color(0xFFB8F5CF)),
        child: const fl.Padding(padding: fl.EdgeInsets.all(16), child: Markdown(code)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    final Map<String, fl.Color?> colours = codeColours(tester, 'final count');
    expect(colours['final'], isNull);
    expect(colours['"hi"'], isNull);
    expect(colours['0'], Tokens.light.warning);
  });

  testWidgets('code with no language, or one it does not know, is left as it was', (WidgetTester tester) async {
    await show(tester, const Markdown('```\nfinal a = 1;\n```\n\n```klingon\nfinal b = 2;\n```'));
    expect(codeColours(tester, 'final a').values.whereType<fl.Color>().toSet(), hasLength(1));
    expect(codeColours(tester, 'final b').values.whereType<fl.Color>().toSet(), hasLength(1));
  });
}
