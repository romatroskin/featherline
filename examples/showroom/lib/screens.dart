import 'package:featherline/featherline.dart';

import 'basics.dart';
import 'cookbook.dart';
import 'forms.dart';
import 'layouts.dart';
import 'looks.dart';
import 'places.dart';

// A coffee roastery's back room: one screen for each component that needs
// a look on a device. Every text is written in place, since this app has
// one language and exists to be looked at.

final List<Screen> allScreens = [
  home,
  textScreen,
  rowsScreen,
  listsScreen,
  fieldsScreen,
  choosingScreen,
  layoutScreen,
  picturesScreen,
  questionsScreen,
  floatingScreen,
  movingScreen,
  labelsScreen,
  swipeScreen,
  drawingScreen,
  cookbookScreen,
  looksScreen,
  rangeScreen,
  datesScreen,
  tableScreen,
  overlaysScreen,
  segmentsScreen,
  markdownScreen,
  scrollScreen,
  tabsScreen,
  beansTab,
  cupsTab,
  youTab,
];

// --- Home -----------------------------------------------------------------

final Screen0 home = screen('/', homeView, examples: [example('list')]);

Widget homeView() => Page(title: 'Showroom', [
  Tile('Text and buttons', subtitle: 'Text, Button', onTap: textScreen.go()),
  Tile(
    'Rows, checks and switches',
    subtitle: 'Tile, Check, Switch',
    onTap: rowsScreen.go(),
  ),
  Tile(
    'Lists and their states',
    subtitle: 'ListOf, Message, Spinner',
    onTap: listsScreen.go(),
  ),
  Tile('Text fields', subtitle: 'Input', onTap: fieldsScreen.go()),
  Tile(
    'Choosing',
    subtitle: 'Choose, Select, DateInput, TimeInput',
    onTap: choosingScreen.go(),
  ),
  Tile(
    'Layout',
    subtitle: 'Row, Column, Grid, Box, Adaptive',
    onTap: layoutScreen.go(),
  ),
  Tile(
    'Pictures and icons',
    subtitle: 'Pager, Image, Icon',
    onTap: picturesScreen.go(),
  ),
  Tile(
    'Questions and sheets',
    subtitle: 'confirm, alert, sheet',
    onTap: questionsScreen.go(),
  ),
  Tile(
    'Tooltips and menus',
    subtitle: 'Tooltip, Menu, Anchored',
    onTap: floatingScreen.go(),
  ),
  Tile(
    'Things that move',
    subtitle: 'Accordion, Unfold, Progress, Skeleton',
    onTap: movingScreen.go(),
  ),
  Tile(
    'Badges, avatars and callouts',
    subtitle: 'Badge, Avatar, Callout',
    onTap: labelsScreen.go(),
  ),
  Tile('Swipe and drag', subtitle: 'Swipe, Pull', onTap: swipeScreen.go()),
  Tile('Drawing', subtitle: 'Ring, Draw', onTap: drawingScreen.go()),
  Tile(
    'Cookbook',
    subtitle: 'Rating, like button, avatar stack, stat card, info hint',
    onTap: cookbookScreen.go(),
  ),
  Tile(
    'Styles and your own components',
    subtitle: 'Style, Component, Pressable',
    onTap: looksScreen.go(),
  ),
  Tile(
    'Sliders and steppers',
    subtitle: 'Slider, Stepper',
    onTap: rangeScreen.go(),
  ),
  Tile(
    'Dates',
    subtitle: 'DateRangeInput, DateTimeInput',
    onTap: datesScreen.go(),
  ),
  Tile('Table', subtitle: 'DataTable with sorting', onTap: tableScreen.go()),
  Tile(
    'Toast and drawer',
    subtitle: 'toast, drawer',
    onTap: overlaysScreen.go(),
  ),
  Tile('Segments', subtitle: 'Segments', onTap: segmentsScreen.go()),
  Tile(
    'Markdown',
    subtitle: 'Select and copy text',
    onTap: markdownScreen.go(),
  ),
  Tile(
    'One scroll',
    subtitle: 'Scroll: a strip, a grid and a paged list together',
    onTap: scrollScreen.go(),
  ),
  Tile('Tabs', subtitle: 'tabs, tab', onTap: tabsScreen.go()),
]);

// --- Sliders and steppers -------------------------------------------------

final Cell<double> roastLevel = state(0.4);
final Cell<double> dropTemperature = state(205);
final Cell<int> bags = state(2);

final Screen0 rangeScreen = screen(
  '/range',
  rangeView,
  examples: [
    example('as it starts'),
    example('at the ends', [
      roastLevel.withValue(1),
      dropTemperature.withValue(180),
      bags.withValue(12),
    ]),
  ],
);

Widget rangeView() => Page(title: 'Sliders and steppers', [
  Slider(roastLevel, label: 'Roast level'),
  Slider(
    dropTemperature,
    label: 'Drop temperature',
    min: 180,
    max: 230,
    step: 5,
    format: (double degrees) => '${degrees.round()} °C',
  ),
  Stepper(bags, label: 'Bags', min: 1, max: 12),
  Text(
    '${bags()} bags, dropped at ${dropTemperature().round()} °C',
    kind: .caption,
  ),
  Slider(_off, label: 'Switched off', enabled: false),
]);

final Cell<double> _off = state(0.25);

// --- Dates ----------------------------------------------------------------

final Cell<DateRange?> harvest = state<DateRange?>(null);
final Cell<DateTime?> pickup = state<DateTime?>(null);

final Screen0 datesScreen = screen(
  '/dates',
  datesView,
  examples: [
    example('empty'),
    example('chosen', [
      harvest.withValue(
        DateRange(DateTime(2027, 1, 11), DateTime(2027, 1, 24)),
      ),
      pickup.withValue(DateTime(2027, 2, 3, 9, 30)),
    ]),
  ],
);

Widget datesView() => Page(title: 'Dates', [
  DateRangeInput(
    harvest,
    label: 'Harvest window',
    hint: 'First and last day',
    clearable: true,
  ),
  DateTimeInput(
    pickup,
    label: 'Pickup',
    hint: 'Day and time',
    step: 15,
    clearable: true,
  ),
  if (harvest() case final DateRange range)
    Text('Harvest: ${formatDateRange(range)}', kind: .caption),
  if (pickup() case final DateTime moment)
    Text('Pickup: ${formatDateTime(moment)}', kind: .caption),
]);

// --- Table ----------------------------------------------------------------

class const Roast(
  final String name,
  final String origin,
  final String process,
  final int kilos,
  final double price,
  final DateTime roasted,
);

final List<Roast> roasts = [
  Roast(
    'Morning Wing',
    'Chiapas, Mexico',
    'Washed',
    120,
    18.5,
    DateTime(2026, 12, 21),
  ),
  Roast(
    'Slow Drift',
    'Huila, Colombia',
    'Honey',
    64,
    22,
    DateTime(2026, 12, 18),
  ),
  Roast(
    'Night Heron',
    'Sidama, Ethiopia',
    'Natural',
    38,
    26.75,
    DateTime(2026, 12, 23),
  ),
  Roast(
    'Plain Brown Bag',
    'Minas Gerais, Brazil',
    'Natural',
    310,
    14,
    DateTime(2026, 12, 9),
  ),
  Roast('Kestrel', 'Nyeri, Kenya', 'Washed', 22, 31, DateTime(2026, 12, 26)),
  Roast(
    'Understory',
    'Oaxaca, Mexico',
    'Washed',
    96,
    19.25,
    DateTime(2026, 12, 15),
  ),
];

final Cell<bool> tableEmpty = state(false);

final Screen0 tableScreen = screen(
  '/table',
  tableView,
  examples: [
    example('six roasts'),
    example('none', [tableEmpty.withValue(true)]),
  ],
);

Widget tableView() => Page(title: 'Table', fullWidth: true, [
  Row([
    const Text('Show it empty'),
    Switch(tableEmpty(), label: 'Show it empty', onChanged: tableEmpty.set),
  ]),
  DataTable<Roast>(
    tableEmpty() ? const [] : roasts,
    label: 'Roasts',
    columns: [
      DataColumn(
        'Roast',
        (Roast roast) => Text(roast.name),
        sortBy: (Roast roast) => roast.name,
      ),
      DataColumn(
        'Origin',
        (Roast roast) => Text(roast.origin),
        sortBy: (Roast roast) => roast.origin,
      ),
      DataColumn('Process', (Roast roast) => Text(roast.process)),
      DataColumn(
        'Roasted',
        (Roast roast) => Text(formatDate(roast.roasted)),
        sortBy: (Roast roast) => roast.roasted,
      ),
      DataColumn(
        'Kilos',
        (Roast roast) => Text(formatNumber(roast.kilos)),
        end: true,
        sortBy: (Roast roast) => roast.kilos,
      ),
      DataColumn(
        'Per kilo',
        (Roast roast) => Text(formatMoney(roast.price, 'USD')),
        end: true,
        sortBy: (Roast roast) => roast.price,
      ),
    ],
    onTap: (Roast roast) => toast('${roast.name}: ${roast.kilos} kg left'),
    empty: 'Nothing roasted yet',
  ),
]);

// --- Toast and drawer -----------------------------------------------------

final Cell<String> place = state('Roasts');

final Screen0 overlaysScreen = screen(
  '/overlays',
  overlaysView,
  examples: [
    example('closed'),
    example('drawer open')
        .then([.tap('Open the drawer'), .see('Green coffee')]),
  ],
);

Widget overlaysView() => Page(title: 'Toast and drawer', [
  Text('Now showing: ${place()}'),
  Button('Open the drawer', onTap: () => drawer<void>(placesMenu)),
  Button('Show a toast', kind: .secondary, onTap: () => toast('Batch saved')),
  Button(
    'Toast with Undo',
    kind: .secondary,
    onTap: () => toast(
      'Batch archived',
      action: 'Undo',
      onAction: () => toast('Batch restored'),
    ),
  ),
  Button(
    'A long toast',
    kind: .secondary,
    onTap: () => toast(
      'The roast log was copied to the clipboard, with all 38 batches from this week',
    ),
  ),
]);

Widget placesMenu() => Column([
  const Text('Back room', kind: .heading),
  for (final String name in const [
    'Roasts',
    'Green coffee',
    'Orders',
    'Cupping notes',
  ])
    Tile(
      name,
      selected: place() == name,
      onTap: () {
        place.set(name);
        close();
      },
    ),
]);

// --- Segments -------------------------------------------------------------

enum Period { day, week, month }

final Cell<Period> period = state(Period.week);

final Screen0 segmentsScreen = screen(
  '/segments',
  segmentsView,
  examples: [
    example('week'),
    example('month', [period.withValue(Period.month)]),
  ],
);

Widget segmentsView() => Page(title: 'Segments', [
  Segments(
    period,
    label: 'Period',
    options: const {
      Period.day: 'Day',
      Period.week: 'Week',
      Period.month: 'Month',
    },
  ),
  Text(switch (period()) {
    Period.day => '4 batches today',
    Period.week => '38 batches this week',
    Period.month => '151 batches this month',
  }),
  Segments(
    _locked,
    label: 'Switched off',
    options: {0: 'Light', 1: 'Medium', 2: 'Dark'},
    enabled: false,
  ),
]);

final Cell<int> _locked = state(1);

// --- Markdown -------------------------------------------------------------

const String cuppingNotes = '''
## Night Heron, batch 12

<p align="center"><i>The 2<sup>nd</sup> roast of the week</i></p>

Dropped at **208 °C** after 9:40. First crack came *early*, so the
development time ran a little long.

Score: <big><font color="seagreen">**86**</font></big> <small>out of 100</small>, <span style="color:#c2410c">a touch dark</span>.

- Blueberry and dark chocolate up front
- A dry, tea-like finish
- [x] Rested four days
- [ ] Cup again on Friday

> Try a slower start next time. The beans were still cold from the
> store room.

Long-press a word to select it, then drag the handles across the
paragraphs. The menu has Copy and Select all. The link still opens on a
tap: [roast log].[^1]

[roast log]: https://featherline.puffpuff.dev
[^1]: A link by name, and a footnote: both are said once, down here.

```
charge 195 °C · turn 1:10 · first crack 7:55 · drop 9:40
```

```json
{"bean": "Kestrel", "charge": 195, "washed": true}
```

<details>
<summary>The curve, written out</summary>

Dry end at **4:30**, first crack at 7:55.<br>
Dropped at 9:40 with H<sub>2</sub>O at 11&nbsp;%.

</details>

| Cup | Score |
|---|--:|
| Aroma | 8.5 |
| Body | 7.75 |
''';

final Cell<String> pasted = state('');

final Screen0 markdownScreen = screen(
  '/markdown',
  markdownView,
  examples: [example('notes')],
);

Widget markdownView() => Page(title: 'Markdown', [
  Markdown(
    cuppingNotes,
    onLink: (String address) => toast('Would open $address'),
  ),
  Input(pasted, label: 'Paste here', hint: 'To see what was copied'),
]);
