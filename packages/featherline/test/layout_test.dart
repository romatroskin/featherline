import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show Rect, Size;
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, Size size, Screen0 home) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('page content is kept to the content width and centred on a wide screen', (
    WidgetTester tester,
  ) async {
    final name = state('');
    final home = screen(
      '/',
      () => Page(title: 'Form', [Input(name, label: 'Name'), Button('Save', onTap: () {})]),
    );

    await pumpAt(tester, const Size(1200, 800), home);
    final Rect button = tester.getRect(find.text('Save'));
    final double width = tester.getSize(find.byType(Button)).width;
    expect(width, lessThanOrEqualTo(Tokens.light.contentWidth));
    expect(width, greaterThan(500));
    expect(button.center.dx, closeTo(600, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a phone the content uses the full width', (WidgetTester tester) async {
    final home = screen('/', () => Page(title: 'Form', [Button('Save', onTap: () {})]));
    await pumpAt(tester, const Size(390, 844), home);
    expect(tester.getSize(find.byType(Button)).width, closeTo(390 - 32, 1));
  });

  testWidgets('fullWidth lets a page use the whole screen', (WidgetTester tester) async {
    final home = screen(
      '/',
      () => Page(title: 'Wide', fullWidth: true, [Button('Save', onTap: () {})]),
    );
    await pumpAt(tester, const Size(1200, 800), home);
    expect(tester.getSize(find.byType(Button)).width, closeTo(1200 - 32, 1));
  });

  testWidgets('text in a row wraps instead of running off the edge', (WidgetTester tester) async {
    const long = 'A label that is much too long to fit on one line beside a checkbox';
    final home = screen(
      '/',
      () => Page(title: 'Row', [
        Row([Check(false, label: 'Agree', onChanged: (_) {}), Text(long)]),
        Row([Text('Short'), Button('Go', onTap: () {})]),
      ]),
    );

    await pumpAt(tester, const Size(360, 640), home);
    expect(tester.takeException(), isNull);
    final Rect text = tester.getRect(find.text(long));
    expect(text.right, lessThanOrEqualTo(360));
    // It wrapped onto more lines than a short text takes.
    expect(text.height, greaterThan(tester.getSize(find.text('Short')).height));
    // A short text keeps its own width, so what follows sits right after it.
    expect(tester.getRect(find.text('Go')).left, lessThan(180));
  });

  testWidgets('a column in a row takes the room that is left', (WidgetTester tester) async {
    final home = screen(
      '/',
      () => Page(title: 'Profile', [
        Row([
          Button('A', onTap: () {}),
          Column([Text('Ana Torres', kind: .heading), Text('@ana-dev', kind: .caption)]),
        ]),
      ]),
    );
    await pumpAt(tester, const Size(360, 640), home);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Ana Torres')).left, greaterThan(tester.getRect(find.text('A')).right));
    expect(tester.getRect(find.text('@ana-dev')).right, lessThanOrEqualTo(360));
  });

  testWidgets('a row works at the trailing end of a tile, where width is not limited', (
    WidgetTester tester,
  ) async {
    final home = screen(
      '/',
      () => Page(title: 'Rows', [
        ListOf([1, 2], (int n) => Tile('Item $n', trailing: Row(gap: .xs, [Text('★'), Text('$n comments')]))),
      ]),
    );
    await pumpAt(tester, const Size(360, 640), home);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('1 comments')).right, lessThanOrEqualTo(360));
    expect(tester.getRect(find.text('Item 1')).right, lessThan(tester.getRect(find.text('1 comments')).left));
  });

  testWidgets('a wrapping row puts what does not fit on the next line', (WidgetTester tester) async {
    final home = screen(
      '/',
      () => Page(title: 'Labels', [
        Row(wrap: true, [for (final String label in <String>['documentation', 'good first issue', 'help wanted', 'bug']) Button(label, onTap: () {})]),
      ]),
    );
    await pumpAt(tester, const Size(320, 700), home);
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('bug')).dy, greaterThan(tester.getTopLeft(find.text('documentation')).dy));
  });
}
