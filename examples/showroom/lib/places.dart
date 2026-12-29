import 'package:featherline/featherline.dart';

import 'basics.dart' show Icons;

// Two things that shape a whole screen: different content in one scroll,
// and tabs.

// --- One scroll ---------------------------------------------------------------

/// Roasts, thirty in pages of ten, as a server would give them.
final Paged<String, int> roasts = paged((int? cursor) async {
  final int page = cursor ?? 1;
  return Chunk<String>([
    for (var n = 1; n <= 10; n++) 'Roast ${(page - 1) * 10 + n}',
  ], next: page < 3 ? page + 1 : null);
});

List<String> roastsUpTo(int count) => [
  for (var n = 1; n <= count; n++) 'Roast $n',
];

final Cell<int> pulls = state(0);

final Screen0 scrollScreen = screen(
  '/scroll',
  scrollView,
  examples: [
    example('the first page', [roasts.withData(roastsUpTo(10), hasMore: true)]),
    example('loading the next page', [roasts.loadingMore(roastsUpTo(10))]),
    example('the next page failed', [roasts.failingMore(roastsUpTo(10))]),
    example('no roasts yet', [roasts.withData(const [])]),
    example('all of them', [roasts.withData(roastsUpTo(30))]),
  ],
);

Widget scrollView() => Page(title: 'One scroll', [
  // A strip of cards, a heading, a grid and a list that loads page by
  // page: all of it moves as one, and pulling it down refreshes.
  Scroll(
    onRefresh: () async {
      pulls.update((int n) => n + 1);
      await roasts.reload();
    },
    [
      Pager(
        const ['Kestrel', 'Heron', 'Wren', 'Dipper', 'Plover'],
        (String bean) => Box([
          Text(bean, kind: .heading),
          const Text('250 g', kind: .caption),
        ], outlined: true),
        label: 'Beans',
        height: 110,
        width: 140,
      ),
      const Text('This week', kind: .heading),
      const Grid(minItemWidth: 130, [
        Box([Text('182 kg', kind: .title), Text('Roasted', kind: .caption)]),
        Box([Text('64', kind: .title), Text('Orders', kind: .caption)]),
      ]),
      Text(
        pulls() == 0
            ? 'Pull the whole screen down to refresh'
            : 'Refreshed ${pulls()} times',
        kind: .caption,
      ),
      const Text('Roasts', kind: .heading),
      roasts.list(
        (String roast) => Tile(roast, subtitle: 'Kestrel, washed'),
        empty: 'No roasts yet',
      ),
    ],
  ),
]);

// --- Tabs -----------------------------------------------------------------------

final Cell<int> cups = state(0);

final Screen0 beansTab = screen(
  '/tabs/beans',
  beansTabView,
  examples: [example('beans')],
);

Widget beansTabView() => Page(title: 'Beans', [
  const Text(
    'Each tab is an ordinary screen. The bar is along the bottom on a '
    'phone and down the side on a wide window.',
    kind: .caption,
  ),
  for (final String bean in const ['Kestrel', 'Heron', 'Wren', 'Dipper'])
    Tile(bean, subtitle: '250 g'),
]);

final Screen0 cupsTab = screen(
  '/tabs/cups',
  cupsTabView,
  examples: [
    example('none yet'),
    example('three', [cups.withValue(3)]),
  ],
);

Widget cupsTabView() => Page(title: 'Cups', [
  Text('${cups()} cups today', kind: .title),
  Button('One more cup', onTap: () => cups.update((int n) => n + 1)),
  const Text(
    'Go to another tab and come back: the count, and how far a tab was '
    'scrolled, are kept.',
    kind: .caption,
  ),
]);

final Screen0 youTab = screen(
  '/tabs/you',
  youTabView,
  examples: [example('you')],
);

Widget youTabView() => Page(title: 'You', [
  const Tile('Ada Lovelace', subtitle: 'Roaster'),
  // Any code can switch to a tab by going to its screen.
  Button('Show my cups', kind: .secondary, onTap: cupsTab.go()),
]);

final Screen0 tabsScreen = tabs(
  '/tabs',
  [
    tab(beansTab, label: () => 'Beans', icon: Icons.folder),
    tab(cupsTab, label: () => 'Cups', icon: Icons.inbox),
    tab(youTab, label: () => 'You', icon: Icons.person),
  ],
  examples: [
    example('the first tab'),
    example('to another tab').then([.tap('Cups'), .see('cups today')]),
    example('a tab keeps its state').then([
      .tap('Cups'),
      .tap('One more cup'),
      .tap('Beans'),
      .see('Kestrel'),
      .tap('Cups'),
      .see('1 cups today'),
    ]),
    example('switching from a button')
        .then([.tap('You'), .tap('Show my cups'), .see('cups today')]),
  ],
);
