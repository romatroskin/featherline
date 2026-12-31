import 'package:featherline/featherline.dart';

// Styles, and a component made from scratch.

/// A small rounded label that can be pressed: a component of the app's own.
class Chip extends Component {
  const Chip(this.label, {super.key, required this.onTap, this.chosen = false});

  final String label;
  final VoidCallback? onTap;
  final bool chosen;

  @override
  Widget build() => Pressable(
    label: label,
    selected: chosen,
    onTap: onTap,
    builder: (context, press) => Box(
      press: press,
      padding: .sm,
      center: true,
      style: const Style(
        radius: 999,
        border: .border,
        hovered: Style(fill: .surface),
        selected: Style(fill: .primary, ink: .onPrimary, border: .primary),
      ),
      [Text(label, kind: .caption)],
    ),
  );
}

const Style pill = Style(
  fill: .primary,
  ink: .onPrimary,
  radius: 999,
  padX: .lg,
  shadow: 4,
  hovered: Style(shadow: 8),
  pressed: Style(shadow: 0, opacity: 0.9),
  disabled: Style(fill: .surface, ink: .muted),
);

final Cell<Set<String>> notes = state(<String>{'Honey'});
final Cell<bool> starred = state(false);

final Screen0 looksScreen = screen(
  '/looks',
  looksView,
  examples: [
    example('as it starts'),
    example('more chosen', [
      notes.withValue({'Honey', 'Orange', 'Cocoa'}),
      starred.withValue(true),
    ]),
    example('choosing').then([.tap('Jasmine'), .see('2 notes chosen')]),
  ],
);

void toggleNote(String note) => notes.update(
  (Set<String> all) =>
      all.contains(note) ? ({...all}..remove(note)) : {...all, note},
);

Widget looksView() => Page(title: 'Styles and your own components', [
  const Text('A component of your own', kind: .heading),
  Row(wrap: true, gap: .xs, [
    for (final String note in const [
      'Orange',
      'Honey',
      'Jasmine',
      'Cocoa',
      'Almond',
    ])
      Chip(note, chosen: notes().contains(note), onTap: () => toggleNote(note)),
    const Chip('Switched off', onTap: null),
  ]),
  Text(
    notes().length == 1 ? '1 note chosen' : '${notes().length} notes chosen',
    kind: .caption,
  ),
  const Text('One button, restyled', kind: .heading),
  Button('A pill with a shadow', style: pill, onTap: () => toast('Pressed')),
  const Button('The same pill, switched off', style: pill, onTap: null),
  Button(
    'Uppercase with square corners',
    style: const Style(radius: 0, uppercase: true),
    onTap: () => toast('Pressed'),
  ),
  Button(
    'Outline only',
    kind: .secondary,
    style: const Style(fill: .none, border: .primary, ink: .primary),
    onTap: () => toast('Pressed'),
  ),
  const Text('Layers, glass and movement', kind: .heading),
  const Motion(
    from: Pose(opacity: 0, moveY: 16),
    child: Text.rich([
      Span('Comes in, with '),
      Span(
        'one word',
        look: TextLook(weight: FontWeight.w800, ink: .primary),
      ),
      Span(' that differs.'),
    ]),
  ),
  const Row([
    Motion(
      steps: [Pose.rest, Pose(scale: 1.6, opacity: 0.4), Pose.rest],
      repeat: true,
      ease: .smooth,
      duration: Duration(seconds: 2),
      child: Badge.dot(tone: .success, label: 'Live'),
    ),
    Text('A dot that breathes', kind: .caption),
  ]),
  const Layers([
    Box(
      [],
      style: Style(
        gradient: [
          Tint.color(Color(0xFF7A4A2A)),
          Tint.color(Color(0xFF2A1A10)),
        ],
        minHeight: 180,
        corners: Corners(topLeft: 28, bottomRight: 28),
      ),
    ),
    Layer(
      at: .bottomLeft,
      inset: .md,
      child: Text('Single origin', kind: .title, color: Color(0xFFFFFFFF)),
    ),
    Layer(
      at: .topRight,
      inset: .md,
      child: Box(
        [Text('Frosted', color: Color(0xFFFFFFFF))],
        padding: .sm,
        style: Style(
          fill: Tint.color(Color(0x40FFFFFF)),
          blur: 10,
          radius: 999,
          padX: .md,
        ),
      ),
    ),
    Layer(
      at: .bottomRight,
      inset: .md,
      child: Box(
        [Text('Tilted')],
        padding: .sm,
        fill: .background,
        style: Style(rotate: -8, shadow: 6),
      ),
    ),
  ]),
  Button(
    'Shrinks when pressed',
    style: const Style(pressed: Style(scale: 0.94)),
    onTap: () => toast('Pressed'),
  ),
  const Text('Rows, checks and switches, restyled', kind: .heading),
  Tile(
    'A row as a card',
    subtitle: 'Tap to choose it',
    selected: starred(),
    style: const Style(
      fill: .surface,
      radius: 14,
      padX: .md,
      selected: Style(fill: .primary, ink: .onPrimary),
    ),
    onTap: () => starred.update((bool on) => !on),
  ),
  Tile(
    'A round check that fills red',
    leading: Check(
      starred(),
      label: 'A round check that fills red',
      style: const Style(
        radius: 12,
        selected: Style(fill: .danger, border: .danger),
      ),
      onChanged: starred.set,
    ),
  ),
  Tile(
    'A switch that turns dark',
    trailing: Switch(
      starred(),
      label: 'A switch that turns dark',
      style: const Style(
        selected: Style(fill: .text, border: .text),
      ),
      onChanged: starred.set,
    ),
  ),
  const Text('Boxes with a style', kind: .heading),
  const Box([
    Text('A soft shadow and large corners'),
  ], style: Style(radius: 20, shadow: 6)),
  const Box(
    [Text('An exact colour, the same in light and dark')],
    style: Style(
      fill: Tint.color(Color(0xFF6B3F1D)),
      ink: Tint.color(Color(0xFFFFF4E6)),
    ),
  ),
]);
