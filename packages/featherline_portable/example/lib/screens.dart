// A small catalogue, written once. In the app these are Featherline's
// widgets; `dart run example/tool/site.dart` writes the same screens out
// as a website. Nothing here knows which.
import 'package:featherline_portable/portable.dart';

class Kite {
  const Kite(this.id, this.name, this.line, this.notes);

  final String id;
  final String name;
  final String line;
  final String notes;
}

const List<Kite> kites = <Kite>[
  Kite('heron', 'Heron', 'A light-wind delta, 2.1 m', '''
Flies from **6 km/h**. The spars are carbon; the sail is ripstop.

- Wingspan: 2.1 m
- Line: 25 kg, 60 m
- [x] Folds to 90 cm

> Keep the bridle dry. It stretches when wet.

| Wind | Tail |
|---|---|
| Under 10 km/h | None |
| Over 20 km/h | 3 m |

<details><summary>Assembly</summary>

Slide the spreader in last, and never force it.

</details>
'''),
  Kite('kestrel', 'Kestrel', 'A stunt kite with two lines', '''
For winds of 12 to 35 km/h. Two lines of 30 m, with straps.

Start with the kite *on its back*, lines taut, and step backwards.
'''),
  Kite('wren', 'Wren', 'A pocket sled for children', '''
No spars and nothing to break. It packs into its own tail.
'''),
];

final Screen0 home = screen(
  '/',
  () => Page(title: 'Kites', [
    const Text('Three kites, each with its own page.', kind: TextKind.caption),
    Column(gap: Gap.none, [
      for (final Kite kite in kites)
        Tile(kite.name, subtitle: kite.line, onTap: kiteScreen.go(kite.id)),
    ]),
    Button('About this page', kind: ButtonKind.secondary, onTap: about.go()),
  ]),
);

final Screen1<String> kiteScreen = screenOf<String>('/kites/:id', (String id) {
  final Kite kite = kites.firstWhere((Kite one) => one.id == id);
  return Page(title: kite.name, [
    Text(kite.line, kind: TextKind.heading),
    Markdown(kite.notes),
    Button('All kites', onTap: home.go()),
  ]);
});

int flights = 0;

final Screen0 about = screen(
  '/about',
  () => Page(title: 'About', [
    const Text('Written once', kind: TextKind.heading),
    const Text(
      'These screens are Featherline components. In the app Flutter draws them; on the web they are written out as HTML.',
    ),
    // A tap that does something other than open a screen needs the app's
    // code to run, which a page of plain HTML cannot do.
    Button(
      'Count a flight',
      kind: ButtonKind.secondary,
      onTap: () => flights++,
    ),
  ]),
);
