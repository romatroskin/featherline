# Performance

**No numbers are published yet.** This page says how they are measured,
so that when they are here they can be checked, and so that anyone can
take their own.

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
| Frame times | A journey on the device in profile mode: sign in, fling the list down through ten pages and back, open a repository and come back three times. Flutter's own `watchPerformance` records how long each frame took to build and to draw, and how many were late. |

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

## What the numbers will and will not show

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
something, not a result.
