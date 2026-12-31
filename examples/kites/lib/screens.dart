// A small catalogue: ordinary Featherline screens, as in any app. Its
// kites come from a server. `dart run featherline_html:site
// example/tool/site.dart` writes the same file out as a website.
import 'package:featherline/featherline.dart';

import 'parts.dart';

class Kite {
  const Kite(this.id, this.name, this.line, this.notes, this.light);

  final String id;
  final String name;
  final String line;
  final String notes;

  /// Whether it flies in a light wind.
  final bool light;
}

final Shape<Kite> kiteShape = shape<Kite>(Kite.new, {
  'id': (Kite k) => k.id,
  'name': (Kite k) => k.name,
  'line': (Kite k) => k.line,
  'notes': (Kite k) => k.notes,
  'light': (Kite k) => k.light,
});

/// The shop's server. There is no such host: the app's tests and the site's
/// build answer for it (see `server.dart`), and a page in a browser has
/// only the answers it was written with.
final Api shop = api('https://shop.example');

final Resource<List<Kite>> kites = resource(() => shop.get('/kites', shape: kiteShape.list));
final Resources<String, Kite> kite = resources((String id) => shop.get('/kites/$id', shape: kiteShape));

/// What the list is narrowed to, as it is typed.
final Cell<String> filter = state('');

/// Whether only kites for a light wind are shown.
final Cell<bool> lightOnly = state(false);

bool matches(Kite one) =>
    (!lightOnly() || one.light) && '${one.name} ${one.line}'.toLowerCase().contains(filter().trim().toLowerCase());

// The catalogue: the first of the shop's tabs (see order.dart), so it is
// also what the page at / shows.
final Screen0 home = screen(
  '/shop',
  () => Page(title: 'Kites', [
    Input(filter, label: 'Find a kite', hint: 'A name, or a word'),
    Tile(
      'For a light wind only',
      trailing: Switch(lightOnly(), label: 'For a light wind only', onChanged: lightOnly.set),
    ),
    kites.view((List<Kite> all) {
      final List<Kite> found = all.where(matches).toList();
      return Column([
        Column(gap: Gap.none, [
          for (final Kite one in found) Tile(one.name, subtitle: one.line, onTap: kiteScreen.go(one.id)),
          if (found.isEmpty) const Text('No kite like that.', kind: TextKind.caption),
        ]),
        Button('Ask about a kite', onTap: ask.go()),
        Button('What flyers say', kind: ButtonKind.secondary, onTap: reviewsScreen.go()),
        Button('About this page', kind: ButtonKind.secondary, onTap: about.go()),
      ]);
    }),
  ]),
);

// A list that comes three at a time.
class Review {
  const Review(this.who, this.said);

  final String who;
  final String said;
}

final Shape<Review> reviewShape = shape<Review>(Review.new, {'who': (Review r) => r.who, 'said': (Review r) => r.said});

final Paged<Review, int> reviews = paged((int? after) async {
  final Map<String, Object?> answer = await shop.get<Map<String, Object?>>('/reviews', query: {'after': after ?? 0});
  return Chunk<Review>(reviewShape.list.fromJson(answer['items']), next: answer['next'] as int?);
});

final Screen0 reviewsScreen = screen(
  '/reviews',
  () => Page(title: 'What flyers say', [reviews.list((Review one) => Tile(one.who, subtitle: one.said))]),
);

// A form: two fields with rules, sent to the server.
final Field<String> email = field('', [
  required('Your address, so we can answer'),
  validEmail('That is not an address'),
]);
final Field<String> question = field('', [required('What would you like to know?'), maxLength(400)]);
final Cell<bool> sent = state(false);
final FormGroup askForm = form(
  [email, question],
  submit: () async {
    await shop.post<Object?>('/questions', body: {'email': email(), 'question': question()});
    sent.set(true);
  },
);

final Screen0 ask = screen(
  '/ask',
  () => Page(title: 'Ask about a kite', [
    if (sent())
      const Text('Sent. We answer within a day.', kind: TextKind.heading)
    else ...[
      Input(email, label: 'Your email', kind: InputKind.email, onSubmit: askForm.action),
      Input(question, label: 'Your question', lines: 3),
      if (askForm.submitError != null) const Text('That did not go through. Try again.', kind: TextKind.caption),
      Button(askForm.isSubmitting ? 'Sending' : 'Send', onTap: askForm.action),
    ],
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
    // A look for this one button, over the theme's.
    Button(
      'Count a flight',
      kind: ButtonKind.secondary,
      style: const Style(radius: 4, shadow: 8, pressed: Style(shadow: 0)),
      onTap: () => flights.update((int n) => n + 1),
    ),
    Button('Start again', kind: ButtonKind.danger, onTap: flights() == 0 ? null : () => flights.set(0)),
    Button('One of each component', kind: ButtonKind.secondary, onTap: parts.go()),
  ]),
);
