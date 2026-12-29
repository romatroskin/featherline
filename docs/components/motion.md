# Motion

Loading, failed and loaded states cross-fade, a field's error slides open
and a checkbox fills, all over `Tokens.motion` (200 ms by default). Set it
to `Duration.zero` to turn them off. They are also off when the device asks
for reduced motion.

## Sections that open: Accordion

A heading that opens and closes the content under it.

```dart
Accordion('Shipping', [Text('Sent on Thursdays, by post.')])
Accordion('Returns', subtitle: 'Within 30 days', [Text('...')])
Accordion('Notes', startOpen: true, [Text('...')])
```

One after another in a column they make a list of sections. Each keeps
whether it is open by itself. To decide from outside, pass a state:

```dart
final Cell<bool> showShipping = state(false);

Accordion('Shipping', open: showShipping, [...])
```

Screen readers are told the heading is a button and whether it is
expanded. For content that opens without a heading of its own, `Unfold`
is the part that grows:

```dart
Button('More details', kind: .secondary, onTap: () => more.update((on) => !on)),
Unfold(open: more(), [Text('Roasted on Monday'), Text('Rest it a week')]),
```

While closed, the content takes no room and cannot be reached.

## Work in progress: Progress and Skeleton

```dart
Progress(roasted / total, label: 'Roasting')     // 0 to 1; a change eases
Progress(null, label: 'Uploading')               // how far is not known
```

`Skeleton` stands in for content that is on its way, in the shape the
content will have:

```dart
Skeleton(height: 120)                           // a picture or a card
Skeleton(width: 48, height: 48, radius: 24)     // an avatar
Skeleton.text(lines: 3)                         // a paragraph
```

A list that loads shows a `Spinner` by itself; skeletons are for a screen
where the layout is known before the data is.

## A number that moves: Animated

All of the above are built on `Animated`, and so can a component of your
own be. Give it where a number should be, and it eases there:

```dart
Animated(
  value: chosen ? 1 : 0,
  builder: (double t) => fl.Transform.scale(scale: 1 + 0.1 * t, child: star),
)
```

(`fl.` is raw Flutter, `import 'package:flutter/widgets.dart' as fl;`, for
what the number is applied to.)

* A change halfway through another sets off from where the number is, so
  nothing jumps.
* It takes `Tokens.motion`, or `duration:`, and `curve:` if you want
  another.
* When the device asks for reduced motion it takes no time: the number is
  simply the new value. You write nothing for that.

`Animated.loop` is a number that runs from 0 to 1 again and again, for
something that shows work going on:

```dart
Animated.loop(
  period: const Duration(seconds: 2),
  builder: (double round) => fl.Opacity(opacity: 0.5 + 0.5 * round, child: dot),
)
```

With reduced motion it stays at 0, so make 0 a look that can stand still.
