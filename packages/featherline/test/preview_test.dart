import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a new preview shows its own screen, and navigation stays inside it', (
    WidgetTester tester,
  ) async {
    final second = screen('/second', () => Page(title: 'Second', [Text('Second body')]));
    final first = screen(
      '/first',
      () => Page(title: 'First', [Button('Open second', onTap: second.go())]),
    );
    final other = screen('/other', () => Page(title: 'Other', [Text('Other body')]));

    await tester.pumpWidget(
      Preview(
        key: const ValueKey<int>(1),
        tokens: Tokens.light,
        child: first.preview(const Example('default')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('First'), findsOneWidget);

    // Replacing one preview with another in a single frame must show the
    // new screen, not carry the old one over.
    await tester.pumpWidget(
      Preview(
        key: const ValueKey<int>(2),
        tokens: Tokens.light,
        child: other.preview(const Example('default')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Other body'), findsOneWidget);
    expect(find.text('First'), findsNothing);

    // Navigation started inside a preview happens inside it.
    await tester.pumpWidget(
      Preview(
        key: const ValueKey<int>(3),
        tokens: Tokens.light,
        child: first.preview(const Example('default')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Open second'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Second body'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Open second'), findsOneWidget);
  });
}
