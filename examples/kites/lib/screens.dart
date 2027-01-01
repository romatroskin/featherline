// A small catalogue: ordinary Featherline screens, as in any app. Its
// kites come from a server. `dart run featherline_html:site
// example/tool/site.dart` writes the same file out as a website.
import 'package:featherline/featherline.dart';

import 'order.dart';
import 'parts.dart';
import 'store.dart';

class Kite {
  const Kite(this.id, this.name, this.line, this.notes, this.light, this.price);

  final String id;
  final String name;
  final String line;
  final String notes;

  /// Whether it flies in a light wind.
  final bool light;

  /// What it costs, in euros.
  final int price;
}

final Shape<Kite> kiteShape = shape<Kite>(Kite.new, {
  'id': (Kite k) => k.id,
  'name': (Kite k) => k.name,
  'line': (Kite k) => k.line,
  'notes': (Kite k) => k.notes,
  'light': (Kite k) => k.light,
  'price': (Kite k) => k.price,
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

/// A kite, drawn: a sail in two shades, its spars, and a tail. The same
/// function is a painting in the app and an SVG on the page.
void Function(Canvas canvas, Size size, Paints paints) kiteArt(Tint sail, Tint shade) =>
    (Canvas canvas, Size size, Paints paints) {
      final double w = size.width, h = size.height;
      final Offset top = Offset(w * 0.5, h * 0.04);
      final Offset right = Offset(w * 0.86, h * 0.36);
      final Offset bottom = Offset(w * 0.5, h * 0.78);
      final Offset left = Offset(w * 0.14, h * 0.36);
      canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(right.dx, right.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..lineTo(left.dx, left.dy)
          ..close(),
        paints.fill(sail),
      );
      canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(right.dx, right.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..close(),
        paints.fill(shade),
      );
      final Paint spar = paints.stroke(const Tint.color(Color(0x66FFFFFF)), width: w * 0.012);
      canvas.drawLine(top, bottom, spar);
      canvas.drawLine(left, right, spar);
      canvas.drawPath(
        Path()
          ..moveTo(bottom.dx, bottom.dy)
          ..cubicTo(w * 0.64, h * 0.86, w * 0.36, h * 0.9, w * 0.52, h * 0.99),
        paints.stroke(sail, width: w * 0.016, round: true),
      );
    };

/// Each kite in its own colours.
(Tint, Tint) coloursOf(String id) => switch (id) {
  'heron' => (const Tint.color(Color(0xFF14A39B)), const Tint.color(Color(0xFF0B7A75))),
  'kestrel' => (const Tint.color(Color(0xFFE2603A)), const Tint.color(Color(0xFFB8431F))),
  _ => (const Tint.color(Color(0xFFF2B33D)), const Tint.color(Color(0xFFD9951C))),
};

const TextLook _quote = TextLook(size: 24, weight: FontWeight.w600, height: 1.25);
const TextLook _figure = TextLook(size: 28, weight: FontWeight.w800, spacing: -0.5);

/// The top of the front page: what the shop is, in a line, beside a kite
/// in the air. Side by side where there is room, one over the other on a
/// phone.
Widget hero() => Grid(minItemWidth: 300, gap: Gap.lg, fill: true, [
  Column(align: CrossAxisAlignment.start, [
    const Text('MADE TO ORDER, BY THE SEA', look: eyebrow),
    const Text.rich([Span('Kites for a '), Span('light wind', look: TextLook(ink: Tint.primary))], look: display),
    const Text(
      'Three kites, cut and sewn one at a time. They fly from six kilometres an hour, fold into a rucksack, '
      'and come back to us to be mended for as long as you own them.',
    ),
    Row(wrap: true, [
      Button('Order a kite', onTap: order.go()),
      Button('What flyers say', kind: ButtonKind.secondary, onTap: reviewsScreen.go()),
    ]),
  ]),
  Layers([
    const Styled(
      style: Style(
        gradient: [Tint.color(Color(0xFF7FD8D2)), Tint.color(Color(0xFF0B7A75)), Tint.color(Color(0xFF0A2A2A))],
        gradientAngle: 165,
        radius: 28,
        minHeight: 300,
      ),
    ),
    Layer(
      child: Motion(
        steps: const [Pose.rest, Pose(moveY: -12, rotate: 4), Pose.rest],
        repeat: true,
        ease: Ease.smooth,
        duration: const Duration(seconds: 6),
        child: Draw(
          kiteArt(const Tint.color(Color(0xFFFFFFFF)), const Tint.color(Color(0xFFD7F3F0))),
          label: 'A white kite in the air',
          width: 190,
          height: 250,
        ),
      ),
    ),
    const Layer(
      at: Place.bottomStart,
      inset: Gap.md,
      child: Styled(
        style: Style(
          fill: Tint.color(Color(0x33FFFFFF)),
          ink: Tint.color(Color(0xFFFFFFFF)),
          blur: 10,
          radius: 999,
          padX: Gap.md,
          padY: Gap.xs,
        ),
        child: Text('The Heron, in 7 km/h of wind', kind: TextKind.caption),
      ),
    ),
  ]),
]);

/// One thing the shop promises: a figure, and what it stands for.
class Promise extends Component {
  const Promise(this.figure, this.says, {super.key});

  final String figure;
  final String says;

  @override
  Widget build() => Styled(
    style: const Style(fill: Tint.surface, radius: 20, padX: Gap.md, padY: Gap.md),
    child: Column(gap: Gap.xs, align: CrossAxisAlignment.start, [
      Text(figure, look: _figure),
      Text(says, kind: TextKind.caption),
    ]),
  );
}

// The front page, and the first of the shop's tabs (see order.dart), so it
// is also what the page at / shows.
final Screen0 home = screen(
  '/shop',
  () => Page(title: 'Kites', gap: Gap.lg, [
    hero(),
    const Grid(minItemWidth: 180, fill: true, [
      Promise('6 km/h', 'They fly when nothing else will'),
      Promise('7 days', 'Cut and sewn to your order'),
      Promise('For life', 'Send it back and we mend it'),
    ]),
    Column([
      const Text('The kites', kind: TextKind.heading),
      Input(filter, label: 'Find a kite', hint: 'A name, or a word'),
      Tile(
        'For a light wind only',
        trailing: Switch(lightOnly(), label: 'For a light wind only', onChanged: lightOnly.set),
      ),
      // What is waited for takes the room there is; in a column that
      // scrolls it is as tall as what it shows.
      Styled(
        child: kites.view((List<Kite> all) {
          final List<Kite> found = all.where(matches).toList();
          return Column(gap: Gap.none, [
            for (final Kite one in found)
              Tile(
                one.name,
                subtitle: one.line,
                leading: Draw(kiteArt(coloursOf(one.id).$1, coloursOf(one.id).$2), label: null, width: 40, height: 52),
                trailing: Text('€${one.price}'),
                onTap: kiteScreen.go(one.id),
              ),
            if (found.isEmpty) const Text('No kite like that.', kind: TextKind.caption),
          ]);
        }),
      ),
    ]),
    // Rises into place as the page is scrolled to it: a motion that
    // follows the scroll, not the clock.
    const Motion(
      from: Pose(opacity: 0, moveY: 32),
      follow: Follow.entering(),
      child: Styled(
        style: Style(fill: Tint.surface, radius: 28, padX: Gap.lg, padY: Gap.lg),
        child: Column(align: CrossAxisAlignment.start, [
          Text('“It flies when nothing else will. I have stopped checking the forecast.”', look: _quote),
          Text('Ada, nine seasons with the same sail', kind: TextKind.caption),
        ]),
      ),
    ),
    Row(wrap: true, [
      Button('Ask about a kite', onTap: ask.go()),
      Button('About this page', kind: ButtonKind.secondary, onTap: about.go()),
    ]),
    const Text('Kites · sewn by the sea since 1998 · one source for the app and this page', kind: TextKind.caption),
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
    // Wrapped, so that the page scrolls on a small phone.
    Styled(
      child: kite(id).view(
        (Kite one) => Column([
          Grid(minItemWidth: 260, gap: Gap.lg, fill: true, [
            Layers([
              const Styled(style: Style(fill: Tint.surface, radius: 28, minHeight: 260)),
              Layer(
                child: Draw(
                  kiteArt(coloursOf(one.id).$1, coloursOf(one.id).$2),
                  label: 'The ${one.name}',
                  width: 170,
                  height: 220,
                ),
              ),
            ]),
            Column(align: CrossAxisAlignment.start, [
              Text(one.line, kind: TextKind.heading),
              Text('€${one.price}', look: _figure),
              Row(wrap: true, [
                Button('Add to cart', onTap: () => addToCart(one)),
                Button('Made to order', kind: ButtonKind.secondary, onTap: order.go()),
                Button('All kites', kind: ButtonKind.secondary, onTap: home.go()),
              ]),
            ]),
          ]),
          Markdown(one.notes),
        ]),
      ),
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
