import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart'
    show AxisDirection, EditableText, Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:triage_example/github/client.dart' as api;
import 'package:triage_example/github/sample_server.dart';
import 'package:triage_example/main.dart';
import 'package:triage_example/session/session.dart';
import 'package:triage_example/theme.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }
  }

  testWidgets(
    'sign in, read the inbox, comment on an issue, browse repositories, star one, sign out',
    (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      api.github.use(sample.answer);
      resetSampleServer();
      outbox.retryDelay = null;

      await tester.pumpWidget(
        App(
          title: 'Triage',
          home: home,
          screens: allScreens.skip(1).toList(),
          light: lightTheme,
          dark: darkTheme,
          store: MemoryStore(),
          secrets: MemoryStore(),
          permissions: MemoryPermissions(),
        ),
      );
      await settle(tester);

      // Signed out: the sign-in screen stands in for the whole app, and
      // nothing has been asked of GitHub.
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Repositories'), findsNothing);
      expect(sample.calls, isEmpty);

      await tester.enterText(find.byType(EditableText), sampleToken);
      await tester.tap(find.text('Sign in'));
      await settle(tester);

      // The inbox, with the unread count on its tab.
      expect(
        find.text('Input loses focus when the keyboard language changes'),
        findsOneWidget,
      );
      expect(find.text('Inbox (2)'), findsOneWidget);

      // Opening a notification marks it read and shows the issue.
      await tester.tap(
        find.text('Input loses focus when the keyboard language changes'),
      );
      await settle(tester);
      expect(find.text('#128'), findsOneWidget);
      expect(find.text('bug'), findsOneWidget);
      // The issue's own text is long; the comments are below it.
      await tester.scrollUntilVisible(
        find.textContaining('I can reproduce this', findRichText: true),
        300,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      expect(
        find.textContaining('I can reproduce this', findRichText: true),
        findsOneWidget,
      );
      expect(sample.calls, contains('PATCH /notifications/threads/t1'));

      // Write a comment.
      await tester.enterText(
        find.byType(EditableText),
        'Fixed in the next release.',
      );
      await tester.pump();
      await tester.tap(find.text('Comment'));
      await settle(tester);
      // It is on its way to GitHub, and the field is empty again.
      expect(
        sample.calls,
        contains('POST /repos/puffpuff/featherline/issues/128/comments'),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '',
      );

      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.text('Inbox (1)'), findsOneWidget);

      // Repositories, and the issues of one.
      await tester.tap(find.text('Repositories'));
      await settle(tester);
      expect(find.text('plume'), findsOneWidget);
      await tester.tap(find.text('featherline'));
      await settle(tester);
      expect(find.text('Add a date picker'), findsOneWidget);

      // Star it, and take the star away again.
      expect(find.text('Unstar'), findsNothing);
      await tester.tap(find.text('Star'));
      await settle(tester);
      expect(find.text('Unstar'), findsOneWidget);
      expect(find.text('Star'), findsNothing);
      expect(sample.calls, contains('PUT /user/starred/puffpuff/featherline'));
      await tester.tap(find.text('Unstar'));
      await settle(tester);
      expect(find.text('Star'), findsOneWidget);
      expect(
        sample.calls,
        contains('DELETE /user/starred/puffpuff/featherline'),
      );

      await tester.tap(find.text('Closed'));
      await settle(tester);
      expect(find.text('Text in a row overflows in Spanish'), findsOneWidget);
      expect(find.text('Add a date picker'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await settle(tester);

      // The profile, and signing out.
      await tester.tap(find.text('Profile'));
      await settle(tester);
      expect(find.text('Ana Torres'), findsOneWidget);
      await tester.ensureVisible(find.text('Sign out'));
      await tester.tap(find.text('Sign out'));
      await settle(tester);
      await tester.tap(find.text('Sign out').last);
      await settle(tester);
      expect(find.text('Sign in'), findsOneWidget);
      expect(session.isOpen, false);

      await tester.pumpWidget(const SizedBox.shrink());
      outbox.reset();
    },
  );
}
