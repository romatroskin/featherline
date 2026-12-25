import 'package:flutter_test/flutter_test.dart';
import 'package:featherline/featherline.dart';

void main() {
  testWidgets('a guarded screen shows the fallback until the condition holds', (
    WidgetTester tester,
  ) async {
    final user = state<String?>(null);

    final signIn = screen(
      '/sign-in',
      () => Page(title: 'Sign in', [Button('Continue', onTap: () => user.set('Ana'))]),
    );
    final signedIn = guard(() => user() != null, orElse: signIn);

    final account = screen(
      '/account',
      () => Page(title: 'Account', [
        Text('Hello ${user()}'),
        Button('Sign out', onTap: () => user.set(null)),
      ]),
      requires: signedIn,
    );
    final home = screen(
      '/',
      () => Page(title: 'Home', [Button('Open account', onTap: account.go())]),
    );

    await tester.pumpWidget(App(home: home, screens: [account, signIn]));
    await tester.pump(const Duration(milliseconds: 400));

    // Signed out: opening the account shows the sign-in screen in its place.
    await tester.tap(find.text('Open account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Hello Ana'), findsNothing);

    // Signing in reveals the screen that was asked for. No redirect needed.
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Hello Ana'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);

    // Signing out hides it again.
    await tester.tap(find.text('Sign out'));
    await tester.pump();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Hello Ana'), findsNothing);
  });
}
