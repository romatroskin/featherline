// The same screens as the website's, drawn by Flutter.
import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

import '../example/lib/screens.dart';
import '../example/lib/server.dart';

void main() {
  testWidgets('the screens written for both are an app here', (WidgetTester tester) async {
    shop.use(server.answer);
    await tester.pumpWidget(App(home: home));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Kites'), findsOneWidget);
    expect(find.text('Heron'), findsOneWidget);
    expect(find.text('A stunt kite with two lines'), findsOneWidget);

    await tester.tap(find.text('Heron'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('A light-wind delta, 2.1 m'), findsOneWidget);
    expect(find.textContaining('Keep the bridle dry', findRichText: true), findsOneWidget);
    // The title came with the kite.
    expect(find.text('Heron'), findsOneWidget);
  });
}
