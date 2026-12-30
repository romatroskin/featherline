# Performance

The numbers below were taken on one phone. How they were measured follows
them, so that they can be checked and so that anyone can take their own.

## The numbers

30 December 2026. An iPhone on iOS 27.3.1, connected by cable; Flutter
3.50.4, profile mode. Ten starts and three journeys on each side, the two
sides in turn. The app size is the Android arm64 release APK.

| | Featherline | Riverpod, dio, go_router, Material |
|---|---|---|
| App size | 16.6 MB | 18.4 MB |
| Start-up to first frame, median of 10 | 45 ms | 51 ms |
| Start-up, the middle half of the runs | 37 to 55 ms | 44 to 58 ms |
| Start-up, fastest to slowest | 33 to 91 ms | 39 to 96 ms |
| Frames in a journey | 376 | 436 |
| Building a frame, average | 1.9 ms | 2.2 ms |
| Building a frame, 9 in 10 under | 5.9 ms | 6.4 ms |
| Building a frame, worst of the three runs | 9.7 ms | 20.2 ms |
| Building, a whole journey | 0.70 s | 0.96 s |
| Drawing a frame, average | 1.0 ms | 1.0 ms |
| Drawing a frame, worst of the three runs | 4.9 ms | 46.7 ms |
| Frames late at 60 a second, three runs | 0 | 5 |
| Frames too slow to build for 120 a second, three runs | 14 | 28 |

What can be said from them:

* **Size: 1.8 MB smaller, about a tenth.** This does not vary from run to
  run.
* **Start-up: no difference that can be told.** Featherline's median was
  5 ms lower and it was the faster of the two in six rounds of ten; the
  runs on each side spread over more than that. An earlier set, five
  starts of one side and then five of the other, pointed the other way,
  which is what taking them in turn was for.
* **Frames: both are smooth, and Featherline does less work.** The three
  journeys on each side agree with each other closely: a frame took about
  a seventh less to build, there were fewer frames, and a journey cost
  about a quarter less building in all. Featherline was never late for 60
  frames a second. The other side had one frame in every journey that
  took about 45 ms to draw, and one built late once.
* On a phone that draws 120 times a second a frame has 8.3 ms, and about
  five frames in a journey of 376 took longer than that to build. That is
  the next thing to look at.

What is still to do: an Android phone, memory, and an older phone, where
the same work takes longer and differences show more.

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
