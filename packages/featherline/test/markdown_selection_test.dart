import 'package:featherline/featherline.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

const String note = 'Ship the **wheels** on Friday.\n\nThen read [the guide](https://x.dev/guide).';

/// The middle of [text] on screen, where a finger would press it.
fl.Offset centerOf(WidgetTester tester, String text) {
  final TextRangeContext found = find.textRange.ofSubstring(text).evaluate().single;
  final List<fl.TextBox> boxes = found.renderObject.getBoxesForSelection(
    fl.TextSelection(baseOffset: found.textRange.start, extentOffset: found.textRange.end),
  );
  return found.renderObject.localToGlobal(boxes.first.toRect().center);
}

void main() {
  String? clipboard;

  void useClipboard(WidgetTester tester) {
    clipboard = null;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          clipboard = (call.arguments as Map<Object?, Object?>)['text'] as String?;
          return null;
        case 'Clipboard.getData':
          return <String, Object?>{'text': clipboard};
        case 'Clipboard.hasStrings':
          return <String, Object?>{'value': clipboard != null};
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  }

  Future<void> show(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const fl.Size(390, 800);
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

  testWidgets('a long press selects a word, and the menu copies it', (WidgetTester tester) async {
    useClipboard(tester);
    await show(tester, const Markdown(note));
    await tester.longPressAt(centerOf(tester, 'wheels'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Select all'), findsOneWidget);
    // It is read, not edited.
    expect(find.text('Cut'), findsNothing);
    expect(find.text('Paste'), findsNothing);

    await tester.tap(find.text('Copy'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(clipboard, 'wheels');
  });

  testWidgets('select all reaches across paragraphs', (WidgetTester tester) async {
    useClipboard(tester);
    await show(tester, const Markdown(note));
    await tester.longPressAt(centerOf(tester, 'Friday'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Select all'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Copy'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(clipboard, contains('Ship the wheels on Friday.'));
    expect(clipboard, contains('Then read the guide.'));
  });

  testWidgets('a link still opens on a tap', (WidgetTester tester) async {
    final opened = <String>[];
    await show(tester, Markdown(note, onLink: opened.add));
    await tester.tapOnText(find.textRange.ofSubstring('the guide'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(opened, ['https://x.dev/guide']);
  });

  testWidgets('text marked as not selectable shows no menu', (WidgetTester tester) async {
    useClipboard(tester);
    await show(tester, const Markdown(note, selectable: false));
    await tester.longPressAt(centerOf(tester, 'wheels'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Copy'), findsNothing);
  });
}
