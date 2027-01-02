// The shop as a whole: three tabs, an order form made of the controls for
// choosing, and a drawer of the places that are not tabs. In the app the
// tabs are a bar and the pickers are Featherline's own; on the web each
// tab is a page and the pickers are the browser's.
import 'package:featherline/featherline.dart';

import 'parts.dart';
import 'screens.dart';
import 'store.dart';

const Map<String, String> kiteNames = {'heron': 'Heron', 'kestrel': 'Kestrel', 'wren': 'Wren'};
const Map<String, String> sails = {'ripstop': 'Ripstop', 'silk': 'Silk'};
const Map<String, String> sizes = {'s': 'Small', 'm': 'Medium', 'l': 'Large'};

final Cell<String> orderKite = state('heron');
final Cell<String> orderSail = state('ripstop');
final Cell<String> orderSize = state('m');
final Cell<double> orderLine = state(30);
final Cell<int> orderCount = state(1);
final Cell<DateTime?> orderBy = state<DateTime?>(null);
final Cell<bool> orderGift = state(false);

/// The number of the order once it is placed.
final Cell<String?> placed = state<String?>(null);
final Cell<bool> placing = state(false);

final Computed<String> orderSummary = computed(
  () =>
      '${orderCount()} × ${kiteNames[orderKite()]}, ${sizes[orderSize()]!.toLowerCase()}, '
      '${sails[orderSail()]!.toLowerCase()}, ${orderLine().round()} m of line'
      '${orderGift() ? ', wrapped as a gift' : ''}',
);

Future<void> placeOrder() async {
  if (!await confirm('Place the order?', detail: orderSummary(), action: 'Place it')) {
    return;
  }
  placing.set(true);
  try {
    final Map<String, Object?> answer = await shop.post<Map<String, Object?>>(
      '/orders',
      body: {
        'kite': orderKite(),
        'sail': orderSail(),
        'size': orderSize(),
        'line': orderLine().round(),
        'count': orderCount(),
        'by': orderBy()?.toIso8601String(),
        'gift': orderGift(),
      },
    );
    placed.set('${answer['number'] ?? ''}');
    toast('Order placed');
  } finally {
    placing.set(false);
  }
}

final Screen0 order = screen(
  '/order',
  () => Page(title: 'Order', [
    // A form is easier to read narrow, however wide the page is.
    Styled(
      style: const Style(maxWidth: 560),
      child: Column([
        if (placed() != null)
          Callout(
            'We start on it tomorrow: ${orderSummary()}.',
            title: 'Order ${placed()} is placed',
            tone: Tone.success,
            action: 'Order another',
            onAction: () => placed.set(null),
          )
        else ...[
          Select(orderKite, label: 'Kite', options: kiteNames),
          Choose(orderSail, label: 'Sail', options: sails),
          Segments(orderSize, label: 'Size', options: sizes),
          Slider(orderLine, label: 'Line', min: 10, max: 60, step: 5, format: (double metres) => '${metres.round()} m'),
          Stepper(orderCount, label: 'How many', min: 1, max: 9),
          DateInput(orderBy, label: 'Needed by', clearable: true),
          Tile(
            'Wrap it as a gift',
            trailing: Switch(orderGift(), label: 'Wrap it as a gift', onChanged: orderGift.set),
          ),
          Text(orderSummary(), kind: TextKind.caption),
          Button(placing() ? 'Placing' : 'Place the order', onTap: placing() ? null : placeOrder),
        ],
      ]),
    ),
  ]),
);

/// The places that are not tabs, in a drawer from the side.
/// What goes in the bag, in the order it goes in.
final Cell<List<String>> packing = state(const ['Kite', 'Line', 'Gloves', 'Sunglasses', 'Repair tape']);

/// A list put in order by hand: a row is held and carried in the app; on
/// the page it has a grip, which also takes the arrow keys.
final Screen0 bag = screen(
  '/bag',
  () => Page(title: 'What to pack', [
    ListOf(
      packing(),
      (String thing) => Tile(thing),
      header: const Text('Put it in the order it goes in the bag.', kind: TextKind.caption),
      onMove: (int from, int to) {
        final List<String> all = [...packing()];
        all.insert(to, all.removeAt(from));
        packing.set(all);
      },
    ),
  ]),
);

Widget morePlaces() => Column([
  const Text('More', kind: TextKind.heading),
  for (final (String name, VoidCallback go) in [
    ('What flyers say', reviewsScreen.go()),
    ('Ask about a kite', ask.go()),
    ('One of each component', parts.go()),
    ('What to pack', bag.go()),
  ])
    Tile(
      name,
      onTap: () {
        close();
        go();
      },
    ),
]);

final Screen0 more = screen(
  '/more',
  () => Page(title: 'More', [
    const Text('The tabs hold the shop. The rest is a drawer away.'),
    Button('Open the drawer', kind: ButtonKind.secondary, onTap: () => drawer<void>(morePlaces)),
    Button('Your account', onTap: account.go()),
    Button('About these pages', kind: ButtonKind.secondary, onTap: about.go()),
    Button('What to pack', kind: ButtonKind.secondary, onTap: bag.go()),
    // The app does a little work when it is not in front: see background.dart.
    if (lastTidied().isNotEmpty) Text('Tidied in the background at ${lastTidied()}', kind: TextKind.caption),
  ]),
);

/// The shop: its tabs. The app starts here, and so does the website.
final Screen0 front = tabs('/', [
  tab(home, label: () => 'Shop'),
  tab(order, label: () => 'Order'),
  // The tab says how many are in the cart.
  tab(cartScreen, label: () => cartCount() == 0 ? 'Cart' : 'Cart (${cartCount()})'),
  tab(more, label: () => 'More'),
]);
