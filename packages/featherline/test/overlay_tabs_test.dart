import 'package:featherline/featherline.dart';
import 'package:flutter_test/flutter_test.dart';

enum Sort { newest, oldest }

Widget sortOptions() {
  final taps = keep('taps', () => state(0));
  return Column([
    Text('Sort by', kind: .heading),
    Text('Peeked ${taps()} times'),
    Button('Peek', kind: .secondary, onTap: () => taps.update((n) => n + 1)),
    for (final Sort sort in Sort.values) Tile(sort.name, onTap: () => close(sort)),
  ]);
}

var settingsBuilds = 0;

Widget inboxView() {
  final count = keep('count', () => state(0));
  return Page(title: 'Inbox', [
    Text('Read ${count()}'),
    Button('Read one', onTap: () => count.update((n) => n + 1)),
    Button('To settings', kind: .secondary, onTap: settings.go()),
    Button('Open message', kind: .secondary, onTap: message.go(7)),
  ]);
}

Widget searchView() => Page(title: 'Search', [Text('Find things')]);

Widget settingsView() {
  settingsBuilds++;
  return Page(title: 'Settings', [Text('Options')]);
}

Widget messageView(int id) =>
    Page(title: 'Message $id', [Text('Body $id'), Button('Jump to search', onTap: search.go())]);

final Screen0 inbox = screen('/inbox', inboxView);
final Screen0 search = screen('/search', searchView);
final Screen0 settings = screen('/settings', settingsView);
final Screen1<int> message = screenOf<int>('/messages/:id', messageView);
final Screen0 home = tabs('/', [
  tab(inbox, label: () => 'Inbox'),
  tab(search, label: () => 'Search'),
  tab(settings, label: () => 'Settings'),
]);

final Screen0 cups = screen('/shop/cups', () => Page(title: 'Cups', [const Text('No cups yet')]));
final Screen1<int> bean = screenOf<int>(
  '/shop/beans/:id',
  (int id) => Page(title: 'A bean', [Text('Bean $id'), Button('Its cups', onTap: cups.go())]),
);

void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('dialogs and sheets', () {
    late List<Object?> answers;
    final ask = screen(
      '/',
      () => Page(title: 'Ask', [
        Button(
          'Delete',
          kind: .danger,
          onTap: () async => answers.add(
            await confirm('Delete this note?', detail: 'It cannot be undone.', action: 'Delete', danger: true),
          ),
        ),
        Button(
          'Tell',
          onTap: () async {
            await alert('Saved', detail: 'All done.');
            answers.add('told');
          },
        ),
        Button('Sort', onTap: () async => answers.add(await sheet<Sort>(sortOptions))),
      ]),
    );

    setUp(() => answers = <Object?>[]);

    testWidgets('confirm answers yes, no, and no when dismissed', (WidgetTester tester) async {
      await tester.pumpWidget(App(home: ask));
      await settle(tester);

      await tester.tap(find.text('Delete'));
      await settle(tester);
      expect(find.text('Delete this note?'), findsOneWidget);
      expect(find.text('It cannot be undone.'), findsOneWidget);
      // The question's own Delete button is the last one on screen.
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(find.text('Delete this note?'), findsNothing);
      expect(answers, [true]);

      await tester.tap(find.text('Delete'));
      await settle(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(answers, [true, false]);

      // Tapping outside the question answers no.
      await tester.tap(find.text('Delete'));
      await settle(tester);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(find.text('Delete this note?'), findsNothing);
      expect(answers, [true, false, false]);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('long buttons in a narrow dialog go onto a second line', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final narrow = screen(
        '/',
        () => Page(title: 'Narrow', [
          Button('Ask', onTap: () => confirm('Remove everything?', action: 'Remove everything now')),
        ]),
      );
      await tester.pumpWidget(App(home: narrow));
      await settle(tester);
      await tester.tap(find.text('Ask'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Remove everything now')).top,
        greaterThan(tester.getRect(find.text('Cancel')).bottom),
      );
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('alert waits until it is dismissed', (WidgetTester tester) async {
      await tester.pumpWidget(App(home: ask));
      await settle(tester);
      await tester.tap(find.text('Tell'));
      await settle(tester);
      expect(find.text('Saved'), findsOneWidget);
      expect(answers, isEmpty);
      await tester.tap(find.text('OK'));
      await settle(tester);
      expect(answers, ['told']);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a sheet has state of its own and gives back what it was closed with', (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(App(home: ask));
      await settle(tester);

      await tester.tap(find.text('Sort'));
      await settle(tester);
      expect(find.text('Sort by'), findsOneWidget);
      // On a phone it sits at the bottom edge.
      expect(tester.getRect(find.text('oldest')).bottom, greaterThan(600));
      await tester.tap(find.text('Peek'));
      await tester.pump();
      expect(find.text('Peeked 1 times'), findsOneWidget);
      await tester.tap(find.text('oldest'));
      await settle(tester);
      expect(find.text('Sort by'), findsNothing);
      expect(answers, [Sort.oldest]);

      // Opened again it starts fresh, and dismissing it gives null.
      await tester.tap(find.text('Sort'));
      await settle(tester);
      expect(find.text('Peeked 0 times'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      expect(answers, [Sort.oldest, null]);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('tabs', () {
    Future<void> start(WidgetTester tester, Size size) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      settingsBuilds = 0;
      // Top-level values are made on first use: naming the tabbed screen
      // first is what makes the others its tabs.
      home.path;
      inbox.go()();
      await tester.pumpWidget(App(home: home, screens: [inbox, search, settings, message]));
      await settle(tester);
    }

    testWidgets('switching keeps each tab as it was, and builds a tab when first visited', (WidgetTester tester) async {
      await start(tester, const Size(390, 844));
      expect(find.text('Read 0'), findsOneWidget);
      expect(settingsBuilds, 0);
      // The bar is along the bottom on a phone.
      expect(tester.getCenter(find.text('Search')).dy, greaterThan(700));

      await tester.tap(find.text('Read one'));
      await tester.pump();
      expect(find.text('Read 1'), findsOneWidget);

      await tester.tap(find.text('Search'));
      await settle(tester);
      expect(find.text('Find things'), findsOneWidget);
      expect(find.text('Read 1'), findsNothing);
      expect(settingsBuilds, 0);

      await tester.tap(find.text('Inbox').last);
      await settle(tester);
      expect(find.text('Read 1'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('going to a tab from anywhere switches to it and closes what was on top', (WidgetTester tester) async {
      await start(tester, const Size(390, 844));
      await tester.tap(find.text('To settings'));
      await settle(tester);
      expect(find.text('Options'), findsOneWidget);
      expect(settingsBuilds, greaterThan(0));
      expect(find.byType(BackButton), findsNothing);

      // A screen opened from a tab covers the tabs.
      await tester.tap(find.text('Inbox').last);
      await settle(tester);
      await tester.tap(find.text('Open message'));
      await settle(tester);
      expect(find.text('Body 7'), findsOneWidget);
      expect(find.text('Settings'), findsNothing);

      await tester.tap(find.text('Jump to search'));
      await settle(tester);
      expect(find.text('Find things'), findsOneWidget);
      expect(find.text('Body 7'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a tapped notification that points at a tab switches to it', (WidgetTester tester) async {
      await start(tester, const Size(390, 844));
      noticeTapped('/settings');
      await settle(tester);
      expect(find.text('Options'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      // The bar is still there: nothing was put on top.
      expect(find.text('Search'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('tabs are announced with the chosen one marked, and are large enough', (WidgetTester tester) async {
      final handle = tester.ensureSemantics();
      await start(tester, const Size(390, 844));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Inbox').last),
        isSemantics(label: 'Inbox', isButton: true, isSelected: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Search')),
        isSemantics(label: 'Search', isButton: true, isSelected: false, hasTapAction: true),
      );
      final Size item = tester.getSize(find.bySemanticsLabel('Search'));
      expect(item.height, greaterThanOrEqualTo(48));
      expect(item.width, greaterThanOrEqualTo(48));
      await tester.pumpWidget(const SizedBox.shrink());
      handle.dispose();
    });

    testWidgets('a tab label follows the state it reads', (WidgetTester tester) async {
      final unread = state(2);
      final a = screen('/a', () => Page(title: 'A', [Text('first')]));
      final b = screen('/b', () => Page(title: 'B', [Text('second')]));
      final both = tabs('/', [
        tab(a, label: () => unread() == 0 ? 'Mail' : 'Mail (${unread()})'),
        tab(b, label: () => 'Other'),
      ]);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(App(home: both, screens: [a, b]));
      await settle(tester);
      expect(find.text('Mail (2)'), findsOneWidget);
      unread.set(0);
      await tester.pump();
      expect(find.text('Mail'), findsOneWidget);
      expect(find.text('Mail (2)'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('on a wide screen the tabs run down the side', (WidgetTester tester) async {
      await start(tester, const Size(1100, 800));
      expect(tester.getCenter(find.text('Search')).dx, lessThan(100));
      expect(tester.getCenter(find.text('Settings')).dy, greaterThan(tester.getCenter(find.text('Search')).dy));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
  group('tabs that are not the first screen', () {
    // An app whose first screen is a list, with a tabbed part opened from it.
    final beans = screen(
      '/shop/beans',
      () => Page(title: 'Beans', [
        const Text('Kestrel'),
        Button('To cups', onTap: cups.go()),
        Button('Open a bean', onTap: bean.go(3)),
      ]),
    );
    final shop = tabs('/shop', [tab(beans, label: () => 'Beans'), tab(cups, label: () => 'Cups')]);
    final start = screen(
      '/',
      () => Page(title: 'Start', [
        Button('Open the shop', onTap: shop.go()),
        Button('Straight to cups', onTap: cups.go()),
      ]),
    );

    Future<void> run(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      beans.go()();
      await tester.pumpWidget(App(home: start, screens: [shop, beans, cups, bean]));
      await settle(tester);
    }

    testWidgets('going to a tab switches to it and stays in the tabs', (WidgetTester tester) async {
      await run(tester);
      await tester.tap(find.text('Open the shop'));
      await settle(tester);
      expect(find.text('Kestrel'), findsOneWidget);

      await tester.tap(find.text('To cups'));
      await settle(tester);
      expect(find.text('No cups yet'), findsOneWidget);
      // Still in the shop: the first screen is under it, not showing.
      expect(find.text('Open the shop'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('from a screen above the tabs, it closes that screen and no more', (WidgetTester tester) async {
      await run(tester);
      await tester.tap(find.text('Open the shop'));
      await settle(tester);
      await tester.tap(find.text('Open a bean'));
      await settle(tester);
      expect(find.text('Bean 3'), findsOneWidget);

      await tester.tap(find.text('Its cups'));
      await settle(tester);
      expect(find.text('No cups yet'), findsOneWidget);
      expect(find.text('Bean 3'), findsNothing);
      expect(find.text('Open the shop'), findsNothing);

      // Back leaves the tabs for the first screen.
      back();
      await settle(tester);
      expect(find.text('Open the shop'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('when the tabs are not open, going to a tab opens them on it', (WidgetTester tester) async {
      await run(tester);
      await tester.tap(find.text('Straight to cups'));
      await settle(tester);
      expect(find.text('No cups yet'), findsOneWidget);
      expect(find.text('Open the shop'), findsNothing);

      back();
      await settle(tester);
      expect(find.text('Open the shop'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
