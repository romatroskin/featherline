# Cookbook

Five components made from scratch, each from one or two of Featherline's
parts. They are short enough to copy and change.

This is the code of the Showroom's Cookbook screen
(`examples/showroom/lib/cookbook.dart`). The check tool runs every recipe
in every state, width, text size and theme, so what is on this page is
what works. Where a recipe reaches for raw Flutter it says `fl.`, which is
`import 'package:flutter/widgets.dart' as fl;`.

## Rating: Pressable and Draw

Five stars, each a control of its own with a full touch target and a name
a screen reader says. `Pressable(selected:)` tells the builder which stars
are filled; `Draw` paints them in the theme's colours.

```dart
/// Five stars to choose a rating from.
class Rating extends Component {
  const Rating(this.value, {super.key, required this.onChanged});

  /// How many stars are filled, from 0 to 5.
  final int value;

  /// Called with the star that was pressed. Null switches the rating off.
  final ValueChanged<int>? onChanged;

  @override
  Widget build() => Row(gap: .none, [
    for (var star = 1; star <= 5; star++)
      Pressable(
        label: star == 1 ? '1 star' : '$star stars',
        selected: star <= value,
        onTap: onChanged == null ? null : () => onChanged!(star),
        builder: (context, press) => fl.Center(
          child: Draw(width: 28, height: 28, label: null, (
            canvas,
            size,
            paints,
          ) {
            canvas.drawPath(
              starPath(size),
              press.selected
                  ? paints.fill(.primary)
                  : paints.stroke(.muted, width: 1.5),
            );
          }),
        ),
      ),
  ]);
}

/// A five-pointed star that fills [size].
Path starPath(Size size) {
  final Path path = Path();
  final double outer = size.width / 2;
  final double inner = outer * 0.45;
  for (var point = 0; point < 10; point++) {
    final double reach = point.isEven ? outer : inner;
    final double angle = -math.pi / 2 + point * math.pi / 5;
    final double x = size.width / 2 + reach * math.cos(angle);
    final double y = size.height / 2 + reach * math.sin(angle);
    point == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  return path..close();
}
```

```dart
final stars = state(3);

Rating(stars(), onChanged: stars.set)
```

## Like button: Pressable and Animated

`Animated` eases a number from 0 to 1 when the button is liked. The heart
grows a little on the way and settles. Under reduced motion the number is
simply 1, so there is no bounce and nothing to write for that.

```dart
/// A heart that fills, with a small bounce, when it is liked.
class LikeButton extends Component {
  const LikeButton({super.key, required this.liked, required this.onChanged});

  final bool liked;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build() => Pressable(
    label: liked ? 'Liked' : 'Like',
    selected: liked,
    onTap: onChanged == null ? null : () => onChanged!(!liked),
    builder: (context, press) => fl.Center(
      // The number eases to 1 when liked; the heart grows a little on the
      // way and settles. Under reduced motion it is simply filled.
      child: Animated(
        value: liked ? 1 : 0,
        builder: (double filled) => fl.Transform.scale(
          scale: 1 + 0.25 * math.sin(filled * math.pi),
          child: Draw(width: 26, height: 26, label: null, (
            canvas,
            size,
            paints,
          ) {
            canvas.drawPath(
              heartPath(size),
              liked ? paints.fill(.danger) : paints.stroke(.muted, width: 1.5),
            );
          }),
        ),
      ),
    ),
  );
}

/// A heart that fills [size].
Path heartPath(Size size) {
  final double w = size.width;
  final double h = size.height;
  return Path()
    ..moveTo(w / 2, h * 0.9)
    ..cubicTo(w * -0.1, h * 0.55, w * 0.1, h * 0.05, w / 2, h * 0.3)
    ..cubicTo(w * 0.9, h * 0.05, w * 1.1, h * 0.55, w / 2, h * 0.9)
    ..close();
}
```

## Avatar stack: built-ins, laid over one another

The built-in `Avatar` and `Badge`, placed by hand. This is the kind of
layout Featherline leaves to raw Flutter.

```dart
/// The first few people of a group, overlapping, and how many more.
class AvatarStack extends Component {
  const AvatarStack(this.names, {super.key, this.show = 3, this.size = 36});

  final List<String> names;

  /// How many faces to show before counting the rest.
  final int show;
  final double size;

  @override
  Widget build() {
    final List<String> shown = names.take(show).toList();
    final int more = names.length - shown.length;
    // Each face covers a third of the one before it.
    final double step = size * 2 / 3;
    return fl.SizedBox(
      width: shown.isEmpty
          ? 0
          : step * (shown.length - 1) + size + (more > 0 ? step + 8 : 0),
      height: size,
      child: fl.Stack(
        children: [
          for (final (int index, String name) in shown.indexed)
            fl.PositionedDirectional(
              start: step * index,
              child: Avatar(name, size: size),
            ),
          if (more > 0)
            fl.PositionedDirectional(
              start: step * shown.length + 8,
              top: 0,
              bottom: 0,
              child: fl.Center(child: Badge('+$more', label: '$more more')),
            ),
        ],
      ),
    );
  }
}
```

## Stat card: Box, Text and Badge

No part of its own at all: a `Box` with built-ins inside. A small piece
with no state can also be a plain function that returns a widget.

```dart
/// One number that matters, with what it is and how it moved.
class StatCard extends Component {
  const StatCard(
    this.label,
    this.value, {
    super.key,
    this.change,
    this.good = true,
  });

  final String label;
  final String value;

  /// How the number moved, such as `+12%`.
  final String? change;

  /// Whether that move is welcome.
  final bool good;

  @override
  Widget build() => Box(outlined: true, gap: .xs, [
    Text(label, kind: .caption),
    Row([
      Text(value, kind: .title),
      if (change case final String change)
        Badge(change, tone: good ? .primary : .danger),
    ]),
  ]);
}
```

## Info hint: Pressable and Anchored

A small control that opens a few words beside itself. `Anchored` keeps the
panel on the screen and closes it on a tap outside or Escape. Whether it
is open is state that belongs to this one hint, so it is kept with `keep`.

```dart
/// A small "i" that opens a few words of explanation beside itself.
class InfoHint extends Component {
  const InfoHint(this.words, {super.key});

  final String words;

  @override
  Widget build() {
    // Whether the hint is open belongs to this one hint.
    final Cell<bool> open = keep('open', () => state(false));
    return Anchored(
      open: open(),
      onClose: () => open.set(false),
      align: .center,
      panel: () => fl.ConstrainedBox(
        constraints: const fl.BoxConstraints(maxWidth: 260),
        child: Box(
          [Text(words)],
          style: const Style(
            fill: .surface,
            border: .border,
            radius: 12,
            shadow: 6,
          ),
        ),
      ),
      child: Pressable(
        label: 'More about this',
        selected: open(),
        onTap: () => open.update((bool on) => !on),
        builder: (context, press) => fl.Center(
          child: Box(
            press: press,
            center: true,
            padding: .none,
            style: const Style(
              radius: 999,
              border: .muted,
              fill: .none,
              minHeight: 24,
              selected: Style(
                fill: .primary,
                ink: .onPrimary,
                border: .primary,
              ),
            ),
            const [
              fl.SizedBox(
                width: 24,
                child: fl.Center(child: Text('i', kind: .caption)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

## Checking and looking at your own

Give your components to the check tool and to Plume's states sheet as one
map:

```dart
final components = <String, Widget Function()>{
  'Rating': () => Rating(3, onChanged: (_) {}),
  'Rating, switched off': () => const Rating(2, onChanged: null),
  'Like button, liked': () => LikeButton(liked: true, onChanged: (_) {}),
};

// test/components_test.dart
void main() => checkComponents(components);
```

The check says whether each state passes. Looking at them is still worth
it: it is how a missing label or words that sit off-centre get noticed.
