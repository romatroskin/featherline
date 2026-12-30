# Performance

One set of numbers has been taken, on one phone, once. It is below, with
how it was measured, so that it can be checked and so that anyone can
take their own.

## The first numbers

30 December 2026. An iPhone on iOS 27.3.1, connected by cable; Flutter
3.50.4, profile mode. The app size is the Android arm64 release APK.

| | Featherline | Riverpod, dio, go_router, Material |
|---|---|---|
| App size | 16.6 MB | 18.4 MB |
| Start-up to first frame, median of 5 | 79 ms | 48 ms |
| Start-up, the five runs | 40 to 124 ms | 42 to 98 ms |
| Frames in the journey | 376 | 437 |
| Building a frame, average | 2.0 ms | 2.5 ms |
| Building a frame, 9 in 10 under | 6.1 ms | 7.3 ms |
| Building a frame, worst | 12.4 ms | 14.9 ms |
| Drawing a frame, average | 1.1 ms | 1.1 ms |
| Drawing a frame, worst | 5.1 ms | 44.3 ms |
| Frames late at 60 a second | 0 | 1 |

What can be said from them:

* **Size: 1.8 MB smaller, about a tenth.** This one does not vary from
  run to run.
* **Frames: both are smooth here.** Neither side built a frame late.
  Featherline's frames took a little less to build, and there were fewer
  of them, so the journey cost about 0.75 s of building against 1.1 s.
  The journey ran once on each side, so a difference of this size is a
  hint, not a result. The one late frame on the other side is a single
  frame in a single run.
* **Start-up: not settled.** The other side's median was lower, and the
  runs on each side spread over more than the gap between them. Five runs,
  one side after the other, are too few to say which starts faster, and
  this page does not say it.
* On a phone that draws 120 times a second a frame has 8.3 ms. By that
  measure 17 of Featherline's frames and 22 of the other side's took too
  long to build.

What is still to do: more runs, taken in turn so that a warm or busy
phone affects both sides alike; an Android phone; memory.

## What is compared

The two sides of [`examples/compare`](../../examples/compare/README.md):
the same feature, with the same behaviour tests, built once with
Featherline and once with Riverpod, dio, go_router and Material. A
comparison of two different apps would say nothing.

Both sides run as they ship, with the device's own storage. Only the
network is replaced, by a stand-in that answers at once with three
hundred repositories, so the numbers do not depend on a connection.

## What is measured

| | How |
|---|---|
| App size | The release APK for Android arm64, of the app as it ships (`lib/main.dart`). Optionally the unsigned iOS app. |
| Start-up | `flutter run --profile --trace-startup`: the time from the engine starting to the first frame, five times, the median. |
| Frame times | A journey on the device in profile mode: sign in, fling the list down through ten pages and back, open a repository and come back three times. The test records how long each frame took to build and to draw, summarized with Flutter's own `FrameTimingSummarizer`. |

The journey is the same code on both sides apart from how each finds its
own controls, and it runs without a device in each side's tests, so it
cannot quietly break.

## Taking the numbers

```sh
flutter devices                          # pick a phone or an Android emulator
tool/measure.sh <device id>              # FLUTTER="fvm flutter" tool/measure.sh <device id>
```

It builds both sides, then starts each ten times and takes the journey
three times, the two sides in turn and a different one first each round,
so that a phone which is warm or busy for a while affects both alike. The
first start after an install is not counted. It prints a table; every
number, and every single run, is in `build/measure/report.json`. It takes
about twenty minutes; `tool/measure.sh <device id> 5 1` is a quick look. Connect an iPhone
with a cable: over Wi-Fi the computer often cannot talk to the running
app, and the script stops and says so. The iOS simulator
cannot be used: it runs debug builds only, which say nothing about speed.

## What the numbers do and do not show

* They are for this feature: lists, a form, navigation, a cache. An app
  that is mostly animation, maps or video is decided by other things.
* An emulator's drawing times are the emulator's. Its building times,
  and the difference between the two sides on the same emulator, mean
  more; a real phone means most.
* Size is the whole app, and most of it is Flutter's engine, which both
  sides carry. The difference is the packages on top.
* Memory and battery are not measured.

## Why it might be fast, which is not a measurement

A screen rebuilds only the parts that read a value that changed, and
there is no Material layer underneath. That is a reason to expect
something; the numbers above are what was found.
