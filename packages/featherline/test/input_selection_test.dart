import 'package:featherline/featherline.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show EditableText, EditableTextState, Offset, Rect, Size, TextSelection;
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

void main() {
  String clipboard = '';

  /// The device's clipboard, held here for the test.
  void useClipboard(WidgetTester tester) {
    clipboard = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          clipboard = (call.arguments as Map<Object?, Object?>)['text']! as String;
          return null;
        case 'Clipboard.getData':
          return <String, Object?>{'text': clipboard};
        case 'Clipboard.hasStrings':
          return <String, Object?>{'value': clipboard.isNotEmpty};
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  }

  final note = state('Hello there world');
  final home = screen('/', () => Page(title: 'Note', [Input(note, label: 'Note')]));

  Future<void> open(WidgetTester tester) async {
    useClipboard(tester);
    note.set('Hello there world');
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// A long press inside the first word.
  Future<void> pressFirstWord(WidgetTester tester) async {
    await tester.longPressAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(24, 8));
    await tester.pump(const Duration(milliseconds: 400));
  }

  EditableText field(WidgetTester tester) => tester.widget<EditableText>(find.byType(EditableText));
  TextSelection selection(WidgetTester tester) =>
      tester.state<EditableTextState>(find.byType(EditableText)).textEditingValue.selection;

  testWidgets('a long press selects the word, with handles and a menu', (WidgetTester tester) async {
    await open(tester);
    await pressFirstWord(tester);
    expect(tester.takeException(), isNull);
    expect(selection(tester), const TextSelection(baseOffset: 0, extentOffset: 5));
    expect(field(tester).showSelectionHandles, true);
    expect(find.text('Cut'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Select all'), findsOneWidget);
    // Nothing to paste yet.
    expect(find.text('Paste'), findsNothing);
  });

  testWidgets('the menu is one row high and sits by the field, not down the screen', (WidgetTester tester) async {
    await open(tester);
    await pressFirstWord(tester);
    final Rect copy = tester.getRect(find.text('Copy'));
    final Rect input = tester.getRect(find.byType(EditableText));
    // The whole menu, found from one of its buttons.
    final Size menu = tester.getSize(
      find.ancestor(of: find.text('Copy'), matching: find.byType(fl.DecoratedBox)).first,
    );
    expect(menu.height, lessThan(64));
    expect((copy.center.dy - input.center.dy).abs(), lessThan(120));
  });

  testWidgets('Copy puts the selected text on the clipboard', (WidgetTester tester) async {
    await open(tester);
    await pressFirstWord(tester);
    await tester.tap(find.text('Copy'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(clipboard, 'Hello');
    expect(note(), 'Hello there world');
  });

  testWidgets('Select all, then Cut, empties the field and the state with it', (WidgetTester tester) async {
    await open(tester);
    await pressFirstWord(tester);
    await tester.tap(find.text('Select all'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(selection(tester), const TextSelection(baseOffset: 0, extentOffset: 17));
    await tester.tap(find.text('Cut'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(note(), '');
    expect(clipboard, 'Hello there world');
  });

  testWidgets('Paste replaces the selection with what was copied', (WidgetTester tester) async {
    await open(tester);
    clipboard = 'Goodbye';
    await pressFirstWord(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Paste'), findsOneWidget);
    await tester.tap(find.text('Paste'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(note(), 'Goodbye there world');
  });

  testWidgets('the menu buttons are large enough to tap and are named', (WidgetTester tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await open(tester);
    await pressFirstWord(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('a finger that drags the caret gets a lens over the line, which goes when it lifts', (
    WidgetTester tester,
  ) async {
    await open(tester);
    final Offset start = tester.getTopLeft(find.byType(EditableText)) + const Offset(24, 8);
    final TestGesture finger = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 700));
    await finger.moveBy(const Offset(30, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(fl.RawMagnifier), findsOneWidget);
    // It sits above the finger, clear of it, and on the screen.
    final Rect lens = tester.getRect(find.byType(fl.RawMagnifier));
    expect(lens.bottom, lessThan(start.dy));
    expect(lens.left, greaterThanOrEqualTo(0));
    await finger.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(tester.getRect(find.byType(fl.RawMagnifier)).left, greaterThan(lens.left));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(fl.RawMagnifier), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('where text is selected with a pointer there is no lens', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await open(tester);
    final TestGesture finger = await tester.startGesture(
      tester.getTopLeft(find.byType(EditableText)) + const Offset(24, 8),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await finger.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(fl.RawMagnifier), findsNothing);
    await finger.up();
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('on an iPhone the handles are bars and nothing throws', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await open(tester);
    await pressFirstWord(tester);
    expect(tester.takeException(), isNull);
    expect(field(tester).showSelectionHandles, true);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('on an iPhone with its own menu, a second long press elsewhere does not throw', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.platformDispatcher.supportsShowingSystemContextMenu = true;
    addTearDown(tester.platformDispatcher.resetSupportsShowingSystemContextMenu);
    await open(tester);
    await pressFirstWord(tester);
    expect(tester.takeException(), isNull);
    // The system's menu is still open when the next press asks for it in
    // another place.
    await tester.longPressAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(110, 8));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('on an iPhone with its own menu, a double tap while the menu is open does not throw', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.platformDispatcher.supportsShowingSystemContextMenu = true;
    addTearDown(tester.platformDispatcher.resetSupportsShowingSystemContextMenu);
    await open(tester);
    await pressFirstWord(tester);
    // A double tap selects another word and asks for the menu in the same
    // frame, while the first menu is still open.
    final Offset there = tester.getTopLeft(find.byType(EditableText)) + const Offset(110, 8);
    await tester.tapAt(there);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(there);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('with a mouse there are no handles', (WidgetTester tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await open(tester);
    await tester.tapAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(24, 8));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(24, 8));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    expect(field(tester).showSelectionHandles, false);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the menu speaks the app\'s language', (WidgetTester tester) async {
    await open(tester);
    setLocale('es');
    addTearDown(() => setLocale(null));
    await tester.pump(const Duration(milliseconds: 400));
    await pressFirstWord(tester);
    expect(find.text('Copiar'), findsOneWidget);
    expect(find.text('Seleccionar todo'), findsOneWidget);
  });
}
