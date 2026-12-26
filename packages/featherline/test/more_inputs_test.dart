import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show EditableText, Size, TextInputType;
import 'package:flutter_test/flutter_test.dart';

enum Sort { newest, oldest }

void main() {
  multiLinePaddingTests();
  Future<void> show(WidgetTester tester, Widget Function() content) async {
    final home = screen('/', () => Page(title: 'Inputs', [content()]));
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('a switch toggles, is large enough and is announced as a switch', (
    WidgetTester tester,
  ) async {
    final handle = tester.ensureSemantics();
    final wifi = state(false);
    await show(tester, () => Switch(wifi(), label: 'Wi-Fi', onChanged: wifi.set));

    final Size size = tester.getSize(find.byType(Switch));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Wi-Fi')),
      isSemantics(label: 'Wi-Fi', hasToggledState: true, isToggled: false, hasTapAction: true),
    );

    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(wifi(), true);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Wi-Fi')),
      isSemantics(label: 'Wi-Fi', hasToggledState: true, isToggled: true),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });

  testWidgets('a choice marks the chosen option and follows its state', (
    WidgetTester tester,
  ) async {
    final handle = tester.ensureSemantics();
    final sort = state(Sort.newest);
    await show(
      tester,
      () => Choose(sort, label: 'Sort by', options: const {
        Sort.newest: 'Newest first',
        Sort.oldest: 'Oldest first',
      }),
    );

    Matcher option(String label, {required bool chosen}) => isSemantics(
      label: label,
      hasCheckedState: true,
      isChecked: chosen,
      isInMutuallyExclusiveGroup: true,
      hasTapAction: true,
    );
    expect(tester.getSemantics(find.bySemanticsLabel('Newest first')), option('Newest first', chosen: true));
    expect(tester.getSemantics(find.bySemanticsLabel('Oldest first')), option('Oldest first', chosen: false));

    await tester.tap(find.text('Oldest first'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(sort(), Sort.oldest);
    expect(tester.getSemantics(find.bySemanticsLabel('Oldest first')), option('Oldest first', chosen: true));

    // Changed from elsewhere, the marks follow.
    sort.set(Sort.newest);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSemantics(find.bySemanticsLabel('Newest first')), option('Newest first', chosen: true));

    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });

  testWidgets('a field with several lines keeps line breaks; one line does not', (
    WidgetTester tester,
  ) async {
    final notes = state('');
    final title = state('');
    final home = screen(
      '/',
      () => Page(title: 'Note', [
        Input(title, label: 'Title'),
        Input(notes, label: 'Notes', lines: 3),
      ]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));

    final Finder fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), 'one\ntwo');
    await tester.enterText(fields.at(1), 'one\ntwo');
    await tester.pump();
    expect(title(), 'onetwo');
    expect(notes(), 'one\ntwo');

    final EditableText tall = tester.widget<EditableText>(fields.at(1));
    expect(tall.minLines, 3);
    expect(tall.maxLines, isNull);
    expect(tall.keyboardType, TextInputType.multiline);
    // Three lines are taller than one.
    expect(tester.getSize(fields.at(1)).height, greaterThan(tester.getSize(fields.at(0)).height * 2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the kind of a field picks its keyboard and hides a password', (
    WidgetTester tester,
  ) async {
    final email = state('');
    final password = state('');
    final home = screen(
      '/',
      () => Page(title: 'Sign in', [
        Input(email, label: 'Email', kind: .email),
        Input(password, label: 'Password', kind: .password),
      ]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    final Finder fields = find.byType(EditableText);
    final EditableText first = tester.widget<EditableText>(fields.at(0));
    final EditableText second = tester.widget<EditableText>(fields.at(1));
    expect(first.keyboardType, TextInputType.emailAddress);
    expect(first.obscureText, false);
    expect(first.autocorrect, false);
    expect(second.obscureText, true);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a picture that cannot be loaded leaves a placeholder of its size', (
    WidgetTester tester,
  ) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      () => Row([
        Image('assets/not_there.png', label: 'Logo', width: 40, height: 40),
        Image('assets/also_missing.png', label: null, width: 20, height: 20),
      ]),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Image).first), const Size(40, 40));
    expect(tester.getSemantics(find.bySemanticsLabel('Logo')), isSemantics(label: 'Logo', isImage: true));
    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });

  testWidgets('an icon takes its label for screen readers', (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, () => Row([Icon(const IconData(0x2b), label: 'Add'), Text('New')]));
    expect(find.bySemanticsLabel('Add'), findsOneWidget);
    expect(tester.getSize(find.byType(Icon)), const Size(24, 24));
    await tester.pumpWidget(const SizedBox.shrink());
    handle.dispose();
  });
}

// Appended: the first line of a tall field sits where a one-line field's
// text does, not against the top edge.
void multiLinePaddingTests() {
  testWidgets('text in a field of several lines is as far from the top edge as in a one-line field', (
    WidgetTester tester,
  ) async {
    final one = state('one');
    final many = state('many');
    final home = screen(
      '/',
      () => Page(title: 'Fields', [Input(one, label: 'One'), Input(many, label: 'Many', lines: 3)]),
    );
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    final double first =
        tester.getTopLeft(find.byType(EditableText).first).dy - tester.getTopLeft(find.byType(Input).first).dy;
    final double second =
        tester.getTopLeft(find.byType(EditableText).last).dy - tester.getTopLeft(find.byType(Input).last).dy;
    expect((second - first).abs(), lessThan(1.5));
    expect(tester.takeException(), isNull);
  });
}
