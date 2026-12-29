import 'package:featherline/featherline.dart';

import 'basics.dart' show Icons;

// The components that place things, and pictures.

// --- Layout ------------------------------------------------------------------

final Screen0 layoutScreen = screen(
  '/layout',
  layoutView,
  examples: [example('as it is')],
);

Widget swatch(String name) => Box(
  [Text(name, kind: .caption)],
  outlined: true,
  padding: .sm,
  center: true,
);

Widget layoutView() => Page(title: 'Layout', [
  const Text('Row', kind: .heading),
  Row([swatch('One'), swatch('Two'), swatch('Three')]),
  const Text('Row that wraps', kind: .heading),
  Row(wrap: true, gap: .xs, [
    for (final String note in const [
      'Orange',
      'Honey',
      'Jasmine',
      'Black tea',
      'Cocoa',
      'Red apple',
      'Almond',
      'Brown sugar',
    ])
      swatch(note),
  ]),
  const Text('Column, with small and large gaps', kind: .heading),
  Row(align: CrossAxisAlignment.start, [
    Column(gap: .xs, [swatch('xs'), swatch('xs'), swatch('xs')]),
    Column(gap: .lg, [swatch('lg'), swatch('lg'), swatch('lg')]),
  ]),
  const Text('Grid', kind: .heading),
  Grid(minItemWidth: 120, [
    for (final String lot in const [
      'Lot A',
      'Lot B',
      'Lot C',
      'Lot D',
      'Lot E',
    ])
      Box([
        Text(lot, kind: .heading),
        const Text('60 kg', kind: .caption),
      ], outlined: true),
  ]),
  const Text('Box', kind: .heading),
  const Box([Text('On the surface colour')]),
  const Box([Text('With an outline')], outlined: true),
  const Box([Text('Filled with the primary colour')], fill: .primary),
  const Box([Text('No fill, centred')], fill: .none, center: true),
  const Text('Adaptive', kind: .heading),
  Adaptive(
    compact: () => const Box([Text('Compact: under 600 wide')], outlined: true),
    medium: () => const Box([Text('Medium: 600 to 840 wide')], outlined: true),
    expanded: () =>
        const Box([Text('Expanded: over 840 wide')], outlined: true),
  ),
]);

// --- Pictures, icons and a carousel ------------------------------------------

const List<(String, String)> farmViews = [
  ('assets/farm_morning.png', 'The farm in the morning'),
  ('assets/farm_noon.png', 'The farm at noon'),
  ('assets/farm_dusk.png', 'The farm at dusk'),
];

final Cell<int> shownView = state(0);

final Screen0 picturesScreen = screen(
  '/pictures',
  picturesView,
  examples: [
    example('first picture'),
    example('last picture', [shownView.withValue(2)]),
  ],
);

Widget farmView((String, String) view) => Image(view.$1, label: view.$2);

Widget picturesView() => Page(title: 'Pictures and icons', [
  const Text('Carousel, one at a time', kind: .heading),
  Pager(farmViews, farmView, label: 'The farm', height: 200, page: shownView),
  Text('Showing ${shownView() + 1} of ${farmViews.length}', kind: .caption),
  const Text('Carousel, with the next one showing', kind: .heading),
  Pager(
    farmViews,
    farmView,
    label: 'The farm, peeking',
    height: 160,
    peek: 0.15,
  ),
  const Text('A strip of cards', kind: .heading),
  Pager(
    const ['Kestrel', 'Heron', 'Wren', 'Dipper', 'Plover', 'Siskin'],
    (String bean) => Box([
      Text(bean, kind: .heading),
      const Text('250 g', kind: .caption),
    ], outlined: true),
    label: 'Beans',
    height: 120,
    width: 140,
    dots: false,
  ),
  const Text('Pictures', kind: .heading),
  const Image('assets/farm_noon.png', label: 'The farm at noon', height: 140),
  const Row([
    Image(
      'assets/farm_dusk.png',
      label: 'Square corners',
      width: 96,
      height: 96,
      rounded: false,
    ),
    Image(
      'assets/farm_dusk.png',
      label: 'A circle',
      width: 96,
      height: 96,
      radius: 48,
    ),
    Image(
      'assets/missing.png',
      label: 'A picture that is missing',
      width: 96,
      height: 96,
    ),
  ]),
  const Text('Icons', kind: .heading),
  const Row([
    Icon(Icons.inbox, label: 'Inbox'),
    Icon(Icons.folder, label: 'Folder'),
    Icon(Icons.person, label: 'Person', size: 32),
    Icon(Icons.comments, label: 'Comments', size: 40),
  ]),
]);
