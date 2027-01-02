// The shop as a shop: a cart that is kept, a checkout with a form, and the
// customer's own pages behind a sign-in. The same source is the app on a
// phone, a tablet and a desktop, and the website.
import 'package:featherline/featherline.dart';

import 'screens.dart';

// --- The cart -------------------------------------------------------------------

/// One line of the cart: a kite, and how many.
class Line {
  const Line(this.kite, this.name, this.price, this.count);

  Line.fromJson(Map<String, Object?> json)
    : kite = json['kite']! as String,
      name = json['name']! as String,
      price = json['price']! as int,
      count = json['count']! as int;

  final String kite;
  final String name;
  final int price;
  final int count;

  Map<String, Object?> toJson() => {'kite': kite, 'name': name, 'price': price, 'count': count};
}

List<Object?> _linesOut(List<Line> lines) => [for (final Line one in lines) one.toJson()];
List<Line> _linesIn(Object? json) => [
  for (final Object? one in json! as List<Object?>) Line.fromJson(one! as Map<String, Object?>),
];

/// What is in the cart. Kept on the device, and by the browser on the web:
/// it is there on the next visit.
final Stored<List<Line>> cart = stored('cart', const <Line>[], toJson: _linesOut, fromJson: _linesIn);

final Computed<int> cartCount = computed(() => cart().fold(0, (int n, Line one) => n + one.count));
final Computed<int> cartTotal = computed(() => cart().fold(0, (int n, Line one) => n + one.count * one.price));

/// Puts one more of [kite] in the cart.
void addToCart(Kite kite) {
  final List<Line> lines = [...cart()];
  final int at = lines.indexWhere((Line one) => one.kite == kite.id);
  if (at < 0) {
    lines.add(Line(kite.id, kite.name, kite.price, 1));
  } else {
    lines[at] = Line(kite.id, kite.name, kite.price, lines[at].count + 1);
  }
  cart.set(lines);
  toast('${kite.name} is in the cart', action: 'See the cart', onAction: cartScreen.go());
}

/// Sets how many of a kite the cart has; none takes its line away.
void setCount(String kite, int count) {
  cart.set([
    for (final Line one in cart())
      if (one.kite != kite) one else if (count > 0) Line(one.kite, one.name, one.price, count),
  ]);
}

/// A small round button with a sign on it and a name of its own: the
/// cart's "one fewer" and "one more".
class RoundButton extends Component {
  const RoundButton(this.sign, {super.key, required this.label, required this.onTap});

  final String sign;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build() => Pressable(
    label: label,
    onTap: onTap,
    builder: (context, press) => Styled(
      press: press,
      center: true,
      style: const Style(
        width: 40,
        height: 40,
        radius: 999,
        border: Tint.border,
        hovered: Style(fill: Tint.surface),
        pressed: Style(scale: 0.94),
      ),
      child: Text(sign),
    ),
  );
}

/// A page's things at a width that reads well, however wide the page is.
Widget _narrow(List<Widget> children) => Styled(style: const Style(maxWidth: 640), child: Column(children));

/// A kite's own picture, small, for a row.
Widget _picture(String kite) =>
    Draw(kiteArt(coloursOf(kite).$1, coloursOf(kite).$2), label: null, width: 40, height: 52);

final Screen0 cartScreen = screen(
  '/cart',
  () => Page(title: 'Cart', [
    _narrow([
      if (cart().isEmpty) ...[
        const Text('Nothing in the cart yet.'),
        Button('See the kites', kind: ButtonKind.secondary, onTap: home.go()),
      ] else ...[
        for (final Line one in cart())
          Tile(
            one.name,
            subtitle: '${one.count} × €${one.price}',
            leading: _picture(one.kite),
            trailing: Row(gap: Gap.xs, [
              RoundButton('−', label: 'One fewer ${one.name}', onTap: () => setCount(one.kite, one.count - 1)),
              RoundButton('+', label: 'One more ${one.name}', onTap: () => setCount(one.kite, one.count + 1)),
            ]),
          ),
        Row([
          const Text('Total', kind: TextKind.heading),
          const Spacer(),
          Text('€${cartTotal()}', kind: TextKind.heading),
        ]),
        Button('Check out', onTap: checkout.go()),
      ],
    ]),
  ]),
);

// --- The customer ---------------------------------------------------------------

/// The customer's sign-in, kept where secrets are kept.
final Stored<String?> token = secret('kites-token');

/// Who is signed in.
final Stored<String> customer = stored('customer', '');

/// When the app last did its work in the background, as the device's
/// clock read it. Empty until it has, and always on the website.
final Stored<String> lastTidied = stored('tidied', '');

final Field<String> who = field('', [required('Your name')]);
final Field<String> whoEmail = field('', [required('Your email'), validEmail('That is not an address')]);

final FormGroup signInForm = form(
  [who, whoEmail],
  submit: () async {
    final Map<String, Object?> answer = await shop.post<Map<String, Object?>>(
      '/session',
      body: {'name': who(), 'email': whoEmail()},
    );
    customer.set(who());
    token.set('${answer['token']}');
  },
);

void signOut() {
  token.clear();
  customer.set('');
}

/// Shown in place of what needs a customer, until there is one.
final Screen0 signIn = screen(
  '/sign-in',
  () => Page(title: 'Sign in', [
    Styled(
      style: const Style(maxWidth: 480),
      child: Column([
        const Text('Your orders are kept with your name. There is no password here: this is a demonstration.'),
        Input(who, label: 'Your name'),
        Input(whoEmail, label: 'Your email', kind: InputKind.email, onSubmit: signInForm.action),
        if (signInForm.submitError != null) const Text('That did not go through. Try again.', kind: TextKind.caption),
        Button(signInForm.isSubmitting ? 'Signing in' : 'Sign in', onTap: signInForm.action),
      ]),
    ),
  ]),
);

/// A customer is needed for the checkout and for the orders.
final Guard signedIn = guard(() => token() != null, orElse: signIn);

// --- The checkout ---------------------------------------------------------------

/// An order that was placed: kept on the device, so the customer has their
/// orders with nothing behind the shop.
class Placed {
  const Placed(this.number, this.lines, this.total, this.street, this.city, this.on);

  Placed.fromJson(Map<String, Object?> json)
    : number = json['number']! as int,
      lines = _linesIn(json['lines']),
      total = json['total']! as int,
      street = json['street']! as String,
      city = json['city']! as String,
      on = DateTime.parse(json['on']! as String);

  final int number;
  final List<Line> lines;
  final int total;
  final String street;
  final String city;
  final DateTime on;

  Map<String, Object?> toJson() => {
    'number': number,
    'lines': _linesOut(lines),
    'total': total,
    'street': street,
    'city': city,
    'on': on.toIso8601String(),
  };
}

final Stored<List<Placed>> history = stored(
  'orders',
  const <Placed>[],
  toJson: (List<Placed> all) => [for (final Placed one in all) one.toJson()],
  fromJson: (Object? json) => [
    for (final Object? one in json! as List<Object?>) Placed.fromJson(one! as Map<String, Object?>),
  ],
);

final Field<String> street = field('', [required('Where it goes')]);
final Field<String> city = field('', [required('The town')]);
final Field<String> postcode = field('', [required('The postcode'), minLength(3)]);

final FormGroup checkoutForm = form(
  [street, city, postcode],
  submit: () async {
    final Map<String, Object?> answer = await shop.post<Map<String, Object?>>(
      '/checkout',
      body: {
        'lines': _linesOut(cart()),
        'street': street(),
        'city': city(),
        'postcode': postcode(),
        // The newest order this customer has, for the stand-in server.
        'after': history().fold<int>(0, (int most, Placed p) => p.number > most ? p.number : most),
      },
    );
    final int number = answer['number']! as int;
    history.set([Placed(number, cart(), cartTotal(), street(), city(), DateTime.now()), ...history()]);
    cart.set(const <Line>[]);
    orderScreen.go(number)();
  },
);

final Screen0 checkout = screen(
  '/checkout',
  requires: signedIn,
  () => Page(title: 'Check out', [
    Styled(
      style: const Style(maxWidth: 560),
      child: Column([
        if (cart().isEmpty)
          const Text('Nothing to check out.')
        else ...[
          Text('${cartCount()} ${cartCount() == 1 ? 'kite' : 'kites'} for ${customer()}: €${cartTotal()}'),
          Input(street, label: 'Street and number'),
          Grid(minItemWidth: 200, fill: true, [
            Input(city, label: 'Town'),
            Input(postcode, label: 'Postcode', onSubmit: checkoutForm.action),
          ]),
          if (checkoutForm.submitError != null)
            const Text('That did not go through. Try again.', kind: TextKind.caption),
          Button(checkoutForm.isSubmitting ? 'Placing the order' : 'Place the order', onTap: checkoutForm.action),
        ],
      ]),
    ),
  ]),
);

// --- The customer's orders ------------------------------------------------------

String _day(DateTime on) => '${on.day}.${on.month}.${on.year}';

/// One order: what was in it, where it goes, and how far along it is.
final Screen1<int> orderScreen = screenOf<int>('/orders/:number', requires: signedIn, (int number) {
  final Placed? one = history().where((Placed p) => p.number == number).firstOrNull;
  if (one == null) {
    return Page(title: 'Order $number', [
      const Text('No such order on this device.'),
      Button('Your orders', kind: ButtonKind.secondary, onTap: account.go()),
    ]);
  }
  return Page(title: 'Order $number', [
    _narrow([
      const Callout('Thank you. We cut the sail this week.', tone: Tone.success),
      const Progress(0.25, label: 'Ordered; sewing is next'),
      for (final Line line in one.lines)
        Tile(line.name, subtitle: '${line.count} × €${line.price}', leading: _picture(line.kite)),
      Row([const Text('Total', kind: TextKind.heading), const Spacer(), Text('€${one.total}', kind: TextKind.heading)]),
      Text('To ${one.street}, ${one.city}. Placed ${_day(one.on)}.', kind: TextKind.caption),
      Button('Your orders', kind: ButtonKind.secondary, onTap: account.go()),
    ]),
  ]);
});

/// The customer's own page: who they are and what they ordered. It needs a
/// customer, so signed out it is the sign-in, at the same address.
final Screen0 account = screen(
  '/account',
  requires: signedIn,
  // On a tablet and a desktop an order opens beside the list of them.
  detail: orderScreen,
  () => Page(title: 'Account', [
    _narrow([
      Row([
        Avatar(customer()),
        Expanded(child: Text(customer(), kind: TextKind.heading)),
        Button('Sign out', kind: ButtonKind.secondary, onTap: signOut),
      ]),
      const Text('Your orders', kind: TextKind.heading),
      if (history().isEmpty) const Text('None yet.', kind: TextKind.caption),
      for (final Placed one in history())
        Tile(
          'Order ${one.number}',
          subtitle: '${one.lines.length == 1 ? one.lines.first.name : '${one.lines.length} kites'}, ${_day(one.on)}',
          leading: _picture(one.lines.first.kite),
          trailing: Text('€${one.total}'),
          onTap: orderScreen.go(one.number),
        ),
    ]),
  ]),
);
