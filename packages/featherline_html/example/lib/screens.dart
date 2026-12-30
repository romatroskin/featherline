// A small catalogue: ordinary Featherline screens, as in any app. Its
// kites come from a server. `dart run featherline_html:site
// example/tool/site.dart` writes the same file out as a website.
import 'package:featherline/featherline.dart';

class Kite {
  const Kite(this.id, this.name, this.line, this.notes);

  final String id;
  final String name;
  final String line;
  final String notes;
}

final Shape<Kite> kiteShape = shape<Kite>(Kite.new, {
  'id': (Kite k) => k.id,
  'name': (Kite k) => k.name,
  'line': (Kite k) => k.line,
  'notes': (Kite k) => k.notes,
});

/// The shop's server. There is no such host: the app's tests and the site's
/// build answer for it (see `server.dart`), and a page in a browser has
/// only the answers it was written with.
final Api shop = api('https://shop.example');

final Resource<List<Kite>> kites = resource(() => shop.get('/kites', shape: kiteShape.list));
final Resources<String, Kite> kite = resources((String id) => shop.get('/kites/$id', shape: kiteShape));

final Screen0 home = screen(
  '/',
  () => Page(title: 'Kites', [
    kites.view(
      (List<Kite> all) => Column(gap: Gap.none, [
        for (final Kite one in all) Tile(one.name, subtitle: one.line, onTap: kiteScreen.go(one.id)),
        Button('About this page', kind: ButtonKind.secondary, onTap: about.go()),
      ]),
    ),
  ]),
);

final Screen1<String> kiteScreen = screenOf<String>(
  '/kites/:id',
  (String id) => Page(title: kite(id).data?.name ?? 'Kite', [
    kite(id).view(
      (Kite one) =>
          Column([Text(one.line, kind: TextKind.heading), Markdown(one.notes), Button('All kites', onTap: home.go())]),
    ),
  ]),
);

final Cell<int> flights = state(0);
final Computed<String> said = computed(
  () => switch (flights()) {
    0 => 'No flights yet.',
    1 => 'One flight.',
    final int n => '$n flights.',
  },
);

final Screen0 about = screen(
  '/about',
  () => Page(title: 'About', [
    const Text('Written once', kind: TextKind.heading),
    const Text(
      'These screens are Featherline components. In the app Flutter draws them; on the web they are written out as HTML.',
    ),
    // A state, something computed from it, and a tap that changes it: in
    // the app Flutter redraws what read it, on the web the page's script
    // writes the page again and puts the difference in place.
    Text(said(), kind: TextKind.heading),
    Button('Count a flight', kind: ButtonKind.secondary, onTap: () => flights.update((int n) => n + 1)),
    Button('Start again', kind: ButtonKind.danger, onTap: flights() == 0 ? null : () => flights.set(0)),
  ]),
);
