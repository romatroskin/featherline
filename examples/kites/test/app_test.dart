// The same screens as the website's, drawn by Flutter.
import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';

import 'package:kites_example/order.dart';
import 'package:kites_example/parts.dart';
import 'package:kites_example/screens.dart';
import 'package:kites_example/server.dart';
import 'package:kites_example/store.dart';
import 'package:kites_example/theme.dart';

/// The shop as it starts: its tabs, and the screens they lead to.
App shopApp() => App(
  home: front,
  screens: [
    home,
    order,
    cartScreen,
    more,
    kiteScreen,
    ask,
    reviewsScreen,
    about,
    parts,
    bag,
    checkout,
    signIn,
    account,
    orderScreen,
  ],
  light: lightTheme,
  dark: darkTheme,
  // Nothing is kept from one test to the next.
  store: MemoryStore(),
  secrets: MemoryStore(),
);

void main() {
  testWidgets('the screens written for both are an app here', (WidgetTester tester) async {
    shop.use(server.answer);
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Kites'), findsOneWidget);
    expect(find.text('Heron'), findsOneWidget);
    expect(find.text('A stunt kite with two lines'), findsOneWidget);
    // The front page: its headline, a price beside each kite, nothing thrown.
    expect(find.textContaining('Kites for a', findRichText: true), findsOneWidget);
    expect(find.text('€180'), findsOneWidget);
    expect(find.text('For life'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The kites are further down a front page that scrolls.
    await tester.ensureVisible(find.text('Heron'));
    await tester.pump();
    await tester.tap(find.text('Heron'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('A light-wind delta, 2.1 m'), findsOneWidget);
    expect(find.textContaining('Keep the bridle dry', findRichText: true), findsOneWidget);
    // The title came with the kite.
    expect(find.text('Heron'), findsOneWidget);
  });

  testWidgets('the filter and the form are the same code too', (WidgetTester tester) async {
    shop.use(server.answer);
    filter.set('');
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(EditableText), 'sled');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Wren'), findsOneWidget);
    expect(find.text('Heron'), findsNothing);

    // The switch narrows the list too.
    await tester.enterText(find.byType(EditableText), '');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Heron'), findsOneWidget);
    expect(find.text('Wren'), findsNothing);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.ensureVisible(find.text('Ask about a kite'));
    await tester.pump();
    await tester.tap(find.text('Ask about a kite'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Sent empty: the rules say what is missing, and nothing is posted.
    final int before = asked;
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Your address, so we can answer'), findsOneWidget);
    expect(asked, before);

    await tester.enterText(find.byType(EditableText).first, 'ada@example.com');
    await tester.enterText(find.byType(EditableText).last, 'Does the Heron fly in rain?');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Send'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sent. We answer within a day.'), findsOneWidget);
    expect(asked, before + 1);
  });

  testWidgets('a list that comes a page at a time', (WidgetTester tester) async {
    shop.use(server.answer);
    await tester.pumpWidget(App(home: reviewsScreen));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('My daughter flew the Wren on her own at four.'), findsOneWidget);
  });

  testWidgets('one of each component is a screen here without a complaint', (WidgetTester tester) async {
    await tester.pumpWidget(App(home: parts, light: lightTheme, dark: darkTheme));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('One of each'), findsOneWidget);
    expect(find.text('Payment failed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the shop is three tabs, and an order is placed with the pickers', (WidgetTester tester) async {
    shop.use(server.answer);
    placed.set(null);
    orderCount.set(1);
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    // The first tab is the catalogue.
    expect(find.text('Heron'), findsOneWidget);
    await tester.tap(find.text('Order').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('How many'), findsOneWidget);
    expect(find.textContaining('1 × Heron, medium, ripstop, 30 m of line'), findsOneWidget);

    await tester.tap(find.text('+'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Silk'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('2 × Heron, medium, silk, 30 m of line'), findsOneWidget);

    final int before = asked;
    await tester.ensureVisible(find.text('Place the order'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Place the order'));
    await tester.pump(const Duration(milliseconds: 500));
    // Asked first; nothing is sent until the answer is yes.
    expect(find.text('Place the order?'), findsOneWidget);
    expect(asked, before);
    await tester.tap(find.text('Place it'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(asked, before + 1);
    expect(find.textContaining('is placed'), findsOneWidget);
    // The toast goes by itself.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('what is not a tab is in a drawer', (WidgetTester tester) async {
    shop.use(server.answer);
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('More').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Open the drawer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('What flyers say'), findsOneWidget);
    await tester.tap(find.text('What flyers say'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Ada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a list is put in order by hand', (WidgetTester tester) async {
    shop.use(server.answer);
    packing.set(const ['Kite', 'Line', 'Gloves', 'Sunglasses', 'Repair tape']);
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    bag.go()();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('What to pack'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Kite')).dy, lessThan(tester.getTopLeft(find.text('Line')).dy));
    final TestGesture finger = await tester.startGesture(tester.getCenter(find.text('Kite')));
    await tester.pump(const Duration(milliseconds: 700));
    final double row = tester.getTopLeft(find.text('Gloves')).dy - tester.getTopLeft(find.text('Line')).dy;
    for (int step = 0; step < 6; step++) {
      await finger.moveBy(Offset(0, row * 1.2 / 6));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(packing().take(2), <String>['Line', 'Kite']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a kite goes in the cart, the checkout needs a customer, and the order is theirs', (
    WidgetTester tester,
  ) async {
    shop.use(server.answer);
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    cart.set(const <Line>[]);
    signOut();
    history.set(const <Placed>[]);
    await settle();
    // Two Herons: the tab says so.
    const Kite heron = Kite('heron', 'Heron', 'A light-wind delta, 2.1 m', '', true, 180);
    addToCart(heron);
    addToCart(heron);
    await settle();
    expect(cartCount(), 2);
    expect(cartTotal(), 360);
    expect(find.text('Cart (2)'), findsOneWidget);
    // The toasts go by themselves.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.text('Cart (2)'));
    await settle();
    expect(find.text('2 × €180'), findsOneWidget);
    expect(find.text('€360'), findsOneWidget);
    setCount('heron', 1);
    await settle();
    expect(find.text('1 × €180'), findsOneWidget);

    // Checking out needs a customer: the sign-in shows in its place.
    await tester.tap(find.text('Check out'));
    await settle();
    expect(find.text('Your name'), findsOneWidget);
    expect(find.text('Street and number'), findsNothing);
    who.set('Ada');
    whoEmail.set('ada@example.com');
    signInForm.submit();
    await settle();
    // Signed in: the same place is now the checkout.
    expect(find.text('Street and number'), findsOneWidget);
    street.set('Quay 4');
    city.set('Whitby');
    postcode.set('YO21');
    checkoutForm.submit();
    await settle();
    await settle();
    // The order is kept, the cart is empty, and the order's page is open.
    expect(history().single.total, 180);
    expect(cart(), isEmpty);
    expect(find.text('Thank you. We cut the sail this week.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // The server forgets its count when the app starts again; the next
    // order still gets a number of its own.
    final int first = history().single.number;
    asked = 0;
    cart.set(const [Line('wren', 'Wren', 45, 1)]);
    street.set('Quay 4');
    city.set('Whitby');
    postcode.set('YO21');
    checkoutForm.submit();
    await settle();
    await settle();
    expect(history().length, 2);
    expect(history().first.number, greaterThan(first));
    expect(find.text('Order ${history().first.number}'), findsOneWidget);
    signOut();
    await settle();
  });

  testWidgets('on a tablet an order opens beside the list of them', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 800);
    addTearDown(tester.view.reset);
    shop.use(server.answer);
    await tester.pumpWidget(shopApp());
    await tester.pump(const Duration(milliseconds: 400));
    Future<void> settle() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    customer.set('Ada');
    token.set('kites-demo');
    history.set([
      Placed(2001, const [Line('heron', 'Heron', 180, 1)], 180, 'Quay 4', 'Whitby', DateTime(2026, 12, 31)),
    ]);
    account.go()();
    await settle();
    expect(find.text('Your orders'), findsOneWidget);
    await tester.tap(find.text('Order 2001'));
    await settle();
    // The order, and the list it came from still beside it.
    expect(find.text('Thank you. We cut the sail this week.'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Thank you. We cut the sail this week.')).dx,
      greaterThan(tester.getTopLeft(find.text('Sign out')).dx - 800),
    );
    expect(tester.takeException(), isNull);
    signOut();
    history.set(const <Placed>[]);
    await settle();
  });
}
