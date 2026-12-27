# Sliders and steppers

Two controls for a number, each bound to a piece of state like
[`Input`](inputs.md).

## Slider

A number chosen by dragging along a track: a volume, a size, a share.

```dart
final volume = state(0.5);
final size = state(16.0);

Slider(volume, label: texts().volume)
Slider(size, label: texts().textSize, min: 12, max: 32, step: 2,
    format: (v) => '${v.round()} pt')
```

| Argument | |
|---|---|
| `label:` | shown above the track and said by screen readers; required |
| `min:`, `max:` | the ends of the track; 0 and 1 unless given |
| `step:` | the distance between values that can be chosen; without it the knob moves freely |
| `format:` | writes the value beside the label; without it the value is a percentage of the range |
| `enabled:` | `false` shows it and stops it from moving |

Dragging moves the knob, a tap on the track sends it there, and the left
and right arrow keys move it one step (a twentieth of the range when
there is no step). A screen reader announces it as a slider with its
value, and can raise and lower it. In a right-to-left language the track
runs the other way.

## Stepper

A whole number raised and lowered one press at a time: guests, copies,
a quantity.

```dart
final guests = state(2);

Stepper(guests, label: texts().guests, min: 1, max: 12)
Stepper(minutes, label: texts().minutes, max: 60, step: 15)
```

The label is at the start of the row, with a minus button, the number
and a plus button at its end. The button that would leave the range is
disabled, and a step never passes an end: from 50 with a step of 15 and
a maximum of 60, plus gives 60.

## Which one

A slider is for a value where roughly right is enough and the range is
what matters. A stepper is for a small exact count. For a number someone
knows and wants to type, use `Input(kind: .number)`.

Both hold their state in a `Cell`, so `stored`, `session.state` and a
form's `field` work as they do for an input:

```dart
final brightness = stored('brightness', 0.8);
Slider(brightness, label: texts().brightness)
```
