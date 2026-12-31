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

## Movement of your own: Motion

A thing that comes in, pulses, floats or turns, said as the poses it
passes through. A `Pose` is how it is drawn at one moment: how clear,
how turned, how large, how far from its place.

```dart
// Comes in from a little below, fading in.
Motion(from: Pose(opacity: 0, moveY: 16), child: card)

// Each card of a list a moment after the one before.
for (final (int i, Kite kite) in kites.indexed)
  Motion(from: Pose(opacity: 0, moveY: 16), delay: Duration(milliseconds: 60 * i), child: KiteCard(kite))

// Breathes without end.
Motion(
  steps: [Pose.rest, Pose(scale: 1.08), Pose.rest],
  repeat: true,
  ease: .smooth,
  duration: Duration(seconds: 2),
  child: Badge.dot(),
)

// Shakes each time the count of failures changes.
Motion(
  steps: [Pose(moveX: -8), Pose(moveX: 8), Pose(moveX: -4), Pose.rest],
  play: failures(),
  child: field,
)
```

With `from`, the child moves from that pose to rest. With `steps` it
passes through each in turn, with the same time between each. It runs
once when the child first appears and again whenever `play` changes;
with `repeat` it runs without end. `ease` says how it gathers speed:
`.enter`, `.exit`, `.smooth`, `.steady`, `.spring`.

Only how the child is drawn changes, never the room it takes. With
reduced motion the child is simply shown in its last pose.

Which to use: a look that changes with a state (pressed, hovered,
selected) already moves by itself, in its `Style`. `Motion` is for
movement that no state stands for. `Animated`, below, is for a number
of your own.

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
