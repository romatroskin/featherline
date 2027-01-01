// One of each: the components that have an HTML twin, on one screen, so
// that the app and the page can be set side by side.
import 'package:featherline/featherline.dart';

final Cell<bool> returnsOpen = state(false);
final Cell<bool> noticeShown = state(true);
final Cell<bool> ticked = state(true);

const TextLook display = TextLook(size: 44, weight: FontWeight.w800, spacing: -1, height: 1.05);
const TextLook eyebrow = TextLook(size: 12, weight: FontWeight.w600, spacing: 1.2, ink: Tint.muted);
const Tint accent = Tint.pair(Color(0xFF7A3EF0), Color(0xFFC9B2FF));

/// A component of this app's own: a small label that can be chosen. The
/// same class is a widget in the app and a button on the page.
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
      padding: Gap.sm,
      center: true,
      style: const Style(
        radius: 999,
        border: Tint.border,
        padX: Gap.md,
        hovered: Style(fill: Tint.surface),
        pressed: Style(scale: 0.95),
        selected: Style(fill: Tint.primary, ink: Tint.onPrimary, border: Tint.primary),
      ),
      [Text(label, kind: TextKind.caption)],
    ),
  );
}

/// Another: a number with what it counts.
class Stat extends Component {
  const Stat(this.value, this.label, {super.key});

  final String value;
  final String label;

  @override
  Widget build() => Box([Text(value, kind: TextKind.heading), Text(label, kind: TextKind.caption)]);
}

/// A third, with state of its own: each counts for itself, and keeps its
/// count while the screen is open.
class Tally extends Component {
  const Tally(this.name, {super.key});

  final String name;

  @override
  Widget build() {
    final Cell<int> count = keep('count', () => state(0));
    return Row([
      Button('$name: ${count()}', kind: ButtonKind.secondary, onTap: () => count.set(count() + 1)),
      Button(
        'Clear',
        kind: ButtonKind.danger,
        onTap: count() == 0
            ? null
            : () async {
                if (await confirm(
                  'Clear $name?',
                  detail: 'Its count goes back to nothing.',
                  action: 'Clear',
                  danger: true,
                )) {
                  count.set(0);
                  toast('$name cleared');
                }
              },
      ),
    ]);
  }
}

final Cell<int> lines = state(2);

// Choosing: each is the phone's own picker in the app and the browser's own
// control on a page.
final Cell<String> size = state('m');
final Cell<String> sail = state('ripstop');
final Cell<String> view = state('list');
final Cell<double> lineLength = state(30);
final Cell<DateTime?> flyOn = state<DateTime?>(null);
final Cell<Time?> flyAt = state<Time?>(null);
final Cell<DateRange?> away = state<DateRange?>(null);

const List<(String, String, int)> stock = [
  ('Heron', 'Light wind', 3),
  ('Kestrel', 'Steady wind', 12),
  ('Wren', 'Any wind', 7),
];

final Cell<String> wind = state('Light');

void bars(Canvas canvas, Size size, Paints paints) {
  const List<double> week = [0.3, 0.45, 0.4, 0.6, 0.75, 0.7, 1];
  final double wide = size.width / week.length;
  for (int day = 0; day < week.length; day++) {
    final Rect bar = Rect.fromLTWH(day * wide + 3, size.height * (1 - week[day]), wide - 6, size.height * week[day]);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, const Radius.circular(4)),
      paints.fill(day == week.length - 1 ? Tint.primary : Tint.border),
    );
  }
}

/// Which kite of the carousel is in sight.
final Cell<int> inSight = state(0);

/// The stop the tray rests on: in, or out.
final Cell<double> tray = state(0.0);

final Screen0 parts = screen(
  '/parts',
  () => Page(title: 'One of each', [
    const Text('Text', kind: TextKind.heading),
    const Text('Body text, as most of a page is.'),
    const Text('A caption, quieter.', kind: TextKind.caption),

    const Text('Buttons', kind: TextKind.heading),
    Row(wrap: true, [
      Button('Primary', onTap: () {}),
      Button('Secondary', kind: ButtonKind.secondary, onTap: () {}),
      Button('Danger', kind: ButtonKind.danger, onTap: () {}),
      const Button('Off', onTap: null),
    ]),

    const Text('Rows', kind: TextKind.heading),
    Column(gap: Gap.none, [
      const Tile('A row', subtitle: 'With a second line'),
      const Tile('A selected row', selected: true),
      Tile(
        'With a tick box',
        trailing: Check(ticked(), label: 'With a tick box', onChanged: ticked.set),
      ),
      const Tile('Ada Lovelace', subtitle: 'Roaster', leading: Avatar('Ada Lovelace'), trailing: Badge('Owner')),
    ]),

    const Text('Badges', kind: TextKind.heading),
    const Row(wrap: true, [
      Badge('Draft'),
      Badge('New', tone: Tone.primary),
      Badge('Overdue', tone: Tone.danger),
      Badge('Paid', tone: Tone.success),
      Badge('Due soon', tone: Tone.warning),
      Badge.dot(tone: Tone.success, label: 'Online'),
      Badge('3', tone: Tone.primary, label: '3 unread', child: Avatar('Grace Hopper')),
    ]),

    const Text('Boxes and a grid', kind: TextKind.heading),
    const Grid(minItemWidth: 120, [
      Box([Text('182 kg', kind: TextKind.heading), Text('Roasted', kind: TextKind.caption)]),
      Box([Text('64', kind: TextKind.heading), Text('Orders', kind: TextKind.caption)]),
      Box(fill: BoxFill.none, outlined: true, [Text('Outlined')]),
      Box(fill: BoxFill.primary, center: true, [Text('Primary')]),
    ]),

    const Text('Callouts', kind: TextKind.heading),
    const Callout('Orders placed today are roasted on Monday.', tone: Tone.neutral),
    if (noticeShown())
      Callout(
        'Your trial ends on Friday.',
        title: 'Heads up',
        action: 'See the plans',
        onAction: () {},
        onDismiss: () => noticeShown.set(false),
      ),
    const Callout('The card ending in 4242 was declined.', title: 'Payment failed', tone: Tone.danger),

    const Text('Progress', kind: TextKind.heading),
    const Progress(0.4, label: 'Roasting'),
    const Row([Spinner(), Text('Waiting for the roaster', kind: TextKind.caption)]),

    const Text('Design of your own', kind: TextKind.heading),
    const Text('NEW THIS WEEK', look: eyebrow),
    const Motion(
      from: Pose(opacity: 0, moveY: 16),
      child: Text.rich([Span('Fly '), Span('further', look: TextLook(ink: Tint.primary))], look: display),
    ),
    const Row([
      Motion(
        steps: [Pose.rest, Pose(scale: 1.6, opacity: 0.4), Pose.rest],
        repeat: true,
        ease: Ease.smooth,
        duration: Duration(seconds: 2),
        child: Badge.dot(tone: Tone.success, label: 'Live'),
      ),
      Text('A dot that breathes', kind: TextKind.caption),
    ]),
    const Layers([
      Box(
        [],
        style: Style(
          gradient: [Tint.color(Color(0xFF0B7A75)), Tint.color(Color(0xFF0A2A2A))],
          minHeight: 180,
          corners: Corners(topLeft: 28, bottomRight: 28),
        ),
      ),
      Layer(
        at: Place.bottomLeft,
        inset: Gap.md,
        child: Text('Heron', kind: TextKind.title, color: Color(0xFFFFFFFF)),
      ),
      Layer(
        at: Place.topRight,
        inset: Gap.md,
        child: Box(
          [Text('Frosted', color: Color(0xFFFFFFFF))],
          padding: Gap.sm,
          style: Style(fill: Tint.color(Color(0x40FFFFFF)), blur: 10, radius: 999, padX: Gap.md),
        ),
      ),
      Layer(
        at: Place.bottomRight,
        inset: Gap.md,
        child: Box([Text('Tilted')], padding: Gap.sm, fill: BoxFill.background, style: Style(rotate: -8, shadow: 6)),
      ),
    ]),
    Button(
      'Shrinks when pressed',
      onTap: () {},
      style: const Style(pressed: Style(scale: 0.94)),
    ),
    const Row([
      Box(
        [],
        style: Style(fill: accent, width: 56, aspect: 1, shadow: 8, shadowTint: accent, shadowY: 6),
      ),
      Box(
        [Text('Lines above and below')],
        fill: BoxFill.none,
        style: Style(
          border: accent,
          borderEdges: Edges(top: 2, bottom: 2),
          radius: 0,
          pad: Edges.symmetric(x: 4, y: 10),
        ),
      ),
    ]),
    const Tile(
      'A row as a card',
      subtitle: 'Gradient, corners and a shadow of its own',
      style: Style(
        gradient: [Tint.surface, Tint.background],
        gradientAngle: 180,
        corners: Corners.top(20),
        padX: Gap.md,
        padY: Gap.sm,
        shadow: 4,
      ),
    ),

    const Text('Components of your own', kind: TextKind.heading),
    Row(wrap: true, [
      for (final String one in const ['Light', 'Steady', 'Strong'])
        Chip(one, chosen: wind() == one, onTap: () => wind.set(one)),
      const Chip('Off', onTap: null),
    ]),
    Row([Stat(wind(), 'Wind chosen'), const Stat('3', 'Kites that suit it')]),
    // On its own a message takes the room left on a screen; among other
    // things, wrapped, it is as tall as its words.
    Styled(
      child: Message(
        'No kites flown yet',
        detail: 'Count a flight to start.',
        action: 'Count one',
        onAction: () => wind.set('Steady'),
      ),
    ),
    Row([
      Ring(lines() / 4, label: 'Lines rigged', size: 56, child: Text('${lines()} of 4')),
      const Ring(null, label: 'Waiting for wind'),
    ]),
    Stepper(lines, label: 'Lines', max: 4),
    Row([
      Tooltip(
        'Opens the wind chart',
        child: Button('Chart', kind: ButtonKind.secondary, onTap: () {}),
      ),
      Menu(
        'Wind',
        items: [
          for (final String one in const ['Light', 'Steady', 'Strong']) MenuItem(one, onTap: () => wind.set(one)),
          const MenuItem('Storm', onTap: null),
          MenuItem('Forget', danger: true, onTap: () => wind.set('Light')),
        ],
      ),
    ]),
    Button(
      'Choose a wind',
      kind: ButtonKind.secondary,
      onTap: () async {
        // A sheet answers with what it was closed with.
        final String? chosen = await sheet<String>(
          () => Column([
            const Text('Which wind today?', kind: TextKind.heading),
            for (final String one in const ['Light', 'Steady', 'Strong']) Tile(one, onTap: () => close(one)),
          ]),
        );
        if (chosen != null) {
          wind.set(chosen);
        }
      },
    ),
    const Tally('Flights'),
    const Tally('Landings'),

    const Text('Choosing', kind: TextKind.heading),
    Select(size, label: 'Size', options: const {'s': 'Small', 'm': 'Medium', 'l': 'Large'}),
    Choose(sail, label: 'Sail', options: const {'ripstop': 'Ripstop', 'silk': 'Silk'}),
    Segments(view, label: 'Show as', options: const {'list': 'List', 'grid': 'Grid'}),
    Slider(lineLength, label: 'Line', min: 10, max: 60, step: 5, format: (double metres) => '${metres.round()} m'),
    DateInput(flyOn, label: 'Fly on', clearable: true),
    TimeInput(flyAt, label: 'At', step: 15, clearable: true),
    DateRangeInput(away, label: 'Away', clearable: true),
    const Text('One at a time', kind: TextKind.heading),
    Pager(
      const ['Heron', 'Kestrel', 'Wren'],
      (String name) => Box([Text(name, kind: TextKind.heading), const Text('Swipe for the next')]),
      label: 'Kites',
      height: 120,
      peek: 0.15,
      page: inSight,
    ),
    Text('In sight: ${const ['Heron', 'Kestrel', 'Wren'][inSight()]}', kind: TextKind.caption),
    Button('Show the Wren', kind: ButtonKind.secondary, onTap: () => inSight.set(2)),
    Swipe(
      end: [
        SwipeAction('Archive', onTap: () => wind.set('Steady')),
        SwipeAction('Delete', tone: Tone.danger, onTap: () => wind.set('Light')),
      ],
      child: const Tile('A row with things behind it', subtitle: 'Swiped in the app, a mark at its end on a page'),
    ),
    Text('Chosen: ${size()}, ${sail()}, ${view()}, ${lineLength().round()} m'),
    const Text('Shadows', kind: TextKind.heading),
    const Row(wrap: true, gap: Gap.lg, [
      Styled(
        style: Style(
          fill: Tint.background,
          radius: 16,
          padX: Gap.md,
          padY: Gap.md,
          shadows: [
            Shade(2, y: 1),
            Shade(24, y: 12, tint: Tint.color(Color(0x26000000))),
          ],
        ),
        child: Text('Two shadows'),
      ),
      Styled(
        style: Style(
          fill: Tint.surface,
          radius: 16,
          padX: Gap.md,
          padY: Gap.md,
          shadows: [Shade(6, y: 2, inner: true, tint: Tint.color(Color(0x40000000)))],
        ),
        child: Text('Pressed in'),
      ),
    ]),

    const Text('A number that follows a drag', kind: TextKind.heading),
    Text(tray() == 0 ? 'The tray is in' : 'The tray is out', kind: TextKind.caption),
    Pull(
      axis: Axis.horizontal,
      stops: const [0, 120],
      at: tray,
      builder: (double pulled) => Styled(
        style: const Style(fill: Tint.surface, radius: 16, padX: Gap.md, padY: Gap.md),
        child: Column([
          Text('Pulled ${pulled.round()} of 120'),
          Progress(pulled / 120, label: 'How far the tray is out'),
        ]),
      ),
    ),
    Button(
      tray() == 0 ? 'Pull it out' : 'Push it back',
      kind: ButtonKind.secondary,
      onTap: () => tray.set(tray() == 0 ? 120 : 0),
    ),

    const Text('A table', kind: TextKind.heading),
    DataTable<(String, String, int)>(
      stock,
      label: 'Kites in stock',
      columns: [
        DataColumn('Kite', (row) => Text(row.$1), sortBy: (row) => row.$1),
        DataColumn('For', (row) => Text(row.$2)),
        DataColumn('In stock', (row) => Text('${row.$3}'), end: true, sortBy: (row) => row.$3),
      ],
    ),
    const Text('A drawing of your own', kind: TextKind.heading),
    Row([
      Draw(width: 72, height: 72, label: '${(ticked() ? 75 : 40)} percent', (Canvas canvas, Size size, Paints paints) {
        final Rect ring = (Offset.zero & size).deflate(6);
        canvas.drawArc(ring, 0, 6.2832, false, paints.stroke(Tint.border, width: 8));
        canvas.drawArc(ring, -1.5708, 6.2832 * (ticked() ? 0.75 : 0.4), false, paints.stroke(Tint.primary, width: 8));
      }),
      const Draw(width: 160, height: 72, label: 'Orders, rising through the week', bars),
      Text(ticked() ? 'Ticked: 75%' : 'Not ticked: 40%', kind: TextKind.caption),
    ]),

    const Text('By the width there is', kind: TextKind.heading),
    Adaptive(
      compact: () => const Box([Text('Narrow: one column, as on a phone.')]),
      medium: () => const Row([
        Expanded(child: Box([Text('Wider: two side by side.')])),
        Expanded(child: Box([Text('As on a tablet.')])),
      ]),
    ),

    Panes(
      start: () => const Box([Text('The first pane')]),
      end: () => const Box([Text('The second pane, beside it where there is room')]),
    ),

    const Text('Things that open', kind: TextKind.heading),
    const Accordion('Shipping', [Text('Two days within Mexico.')], subtitle: 'Opens by itself', startOpen: true),
    Accordion('Returns', const [Text('Thirty days, no questions.')], open: returnsOpen),
    Text(returnsOpen() ? 'Returns is open.' : 'Returns is shut.', kind: TextKind.caption),
  ]),
);
