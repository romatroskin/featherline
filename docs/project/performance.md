# Performance

The numbers below were taken on one phone. How they were measured follows
them, so that they can be checked and so that anyone can take their own.

## The numbers

### With rows made cheaper, after 0.6.1

31 December 2026, later the same day, the same iPhone and journey, three
runs a side. After the measurement below, what a list builds most was
made cheaper: a row laid out without being built twice, padding that is
not animated, a fade made only when a control is pressed.

| | With cheaper rows | Featherline 0.6.1 | Before 0.6 | Usual stack, this run |
|---|---|---|---|---|
| Building a frame, the middle run of three | 0.76 ms | 0.78 ms | 0.74 ms | 1.03 ms |
| Building a frame, each run | 0.82, 0.75, 0.76 ms | not kept | not kept | 1.05, 1.03, 1.02 ms |
| Building a frame, 99 in 100 under | 2.3 ms | 2.4 ms | 2.2 ms | 2.6 ms |
| Building a frame, worst of the three runs | 5.7 ms | 9.2 ms | 4.1 ms | 15.7 ms |
| Frames over 8.3 ms, three runs | 0 | 1 | 0 | 7 |
| Ten flings down the list, each run | 0.84, 0.79, 0.80 s | 0.84 s on average | 0.80 s | 1.10, 1.08, 1.07 s |
| Memory, the most it was | 89 MB | 91 MB | 90 MB | 100 MB |
| App size | 16.7 MB | 15.9 MB | 16.6 MB | 18.4 MB |

What can be said, and what cannot:

* **The middle run built a frame in 0.76 ms, against 0.78 before the
  change and 0.74 before 0.6**: about two thirds of what 0.6 cost came
  back, by that number.
* **The runs differ from each other by more than that.** The first of the
  three was slower in every step, 0.82 ms, and the other two were 0.75
  and 0.76. Three runs cannot tell a gain of three parts in a hundred from
  chance; the two later runs, and no frame over 8.3 ms this time, point
  the same way and no further than that.
* Opening a repository and going back did not change.
* The size of both apps was back where it was the day before, 16.7 and
  18.4 MB. In the 0.6.1 run both were 0.8 MB smaller, which was that run
  and not the code; what holds across all three is the difference between
  the two sides, 1.6 to 1.8 MB.

### The same change, counted on one machine

A phone's runs differ by a few parts in a hundred, which is as much as
the change. So the rows were also built in a test, 300 at a time, with
the change next to the two published versions, on one machine in turn
(`tool/bench.sh`; it runs for every change to the framework). The counts
are exact. The times are from a test run with Flutter's checks on, so
they are slower than an app's and mean something only next to each other.

| 300 tiles, each a button with two lines | With cheaper rows | 0.6.1 | 0.5.8, before the rebuild |
|---|---|---|---|
| Widgets in the tree | 9,470 | 12,169 | 9,469 |
| Building every row again | 72 ms | 117 ms | 91 ms |
| Building it from nothing | 198 ms | 302 ms | 264 ms |

| | With cheaper rows | 0.6.1 | 0.5.8 |
|---|---|---|---|
| 300 tiles with something at each end, built again | 141 ms | 172 ms | 183 ms |
| 300 rows of words and two buttons, built again | 100 ms | 128 ms | 134 ms |

* **A row is as many widgets as before the rebuild**: 9,470 against 9,469
  for 300, where 0.6.1 had 12,169, nine more for each row.
* **In this test, building the rows again takes about a fifth less than
  0.5.8 and over a third less than 0.6.1.** Each side's three rounds lay
  within a tenth of each other, and the sides do not overlap.
* This is building rows and nothing else. A frame on the phone is also
  the list, the text and the drawing, which is why the phone moved by a
  few parts in a hundred and this by tens.

### With 0.6.1, where components are built from primitives

31 December 2026, the same iPhone and the same journey, three runs on each
side in turn. From 0.6 Featherline's own components are built from its
primitives, so a row or a button is a few widgets deeper than the
hand-written one was. This is what that cost. Start-up was not taken
again; the one below is from the day before.

| | Featherline 0.6.1 | Featherline before 0.6 | Riverpod, dio, go_router, Material |
|---|---|---|---|
| App size | 15.9 MB | 16.6 MB | 17.6 MB |
| Frames in a journey | 2,110 | 2,116 | 2,283 |
| Building a frame, average | 0.78 ms | 0.74 ms | 1.04 ms |
| Building a frame, 99 in 100 under | 2.4 ms | 2.2 ms | 2.5 ms |
| Building a frame, worst of the three runs | 9.2 ms | 4.1 ms | 19.9 ms |
| Drawing a frame, average | 0.81 ms | 0.78 ms | 0.72 ms |
| Drawing a frame, worst of the three runs | 5.4 ms | 5.3 ms | 47.5 ms |
| Frames over 8.3 ms, three runs | 1 | 0 | 6 |
| Frames over 16.7 ms, three runs | 0 | 0 | 5 |
| Memory with the list on screen | 75 MB | 75 MB | 84 MB |
| Memory after the journey | 83 MB | 86 MB | 98 MB |
| Memory, the most it was | 91 MB | 90 MB | 98 MB |
| Ten flings down the list, one journey | 0.84 s | 0.80 s | 1.11 s |

What can be said:

* **Building a frame costs about a twentieth more than before 0.6**: 0.78
  ms against 0.74, and 0.84 s against 0.80 for the ten flings. The other
  side, which did not change, moved by a hundredth between the two days,
  so the difference is Featherline's and not the day's.
* **It is still a quarter less than the usual stack.**
* **One frame in 6,330 took longer than 8.3 ms to build**, 9.2 ms, in the
  middle of a fling in the third run. Before 0.6 there was none in three
  runs. One frame cannot say whether that is the deeper components or
  chance; it is written here so that the next measurement can.
* Drawing and memory did not change. Both sides' apps came out 0.8 MB
  smaller than the day before, and were back the run after: that is the
  run and not Featherline;
  the difference between the two is the same.

### Before 0.6

30 December 2026. An iPhone with a 120 a second screen, on iOS 27.3.1,
connected by cable; Flutter 3.50.4, profile mode. Ten starts and three
journeys on each side, the two sides in turn. The app size is the Android
arm64 release APK.

| | Featherline | Riverpod, dio, go_router, Material |
|---|---|---|
| App size | 16.6 MB | 18.4 MB |
| Start-up to first frame, median of 10 | 45 ms | 51 ms |
| Start-up, the middle half of the runs | 37 to 55 ms | 44 to 58 ms |
| Frames in a journey | 2,116 | 2,286 |
| Building a frame, average | 0.74 ms | 1.03 ms |
| Building a frame, 99 in 100 under | 2.2 ms | 2.5 ms |
| Building a frame, worst of the three runs | 4.1 ms | 21.8 ms |
| Drawing a frame, average | 0.78 ms | 0.70 ms |
| Drawing a frame, worst of the three runs | 5.3 ms | 31.4 ms |
| Frames over 8.3 ms, the time a frame has at 120 a second, three runs | 0 | 7 |
| Frames over 16.7 ms, the time at 60 a second, three runs | 0 | 4 |
| Memory with the list on screen | 75 MB | 84 MB |
| Memory after the journey | 86 MB | 98 MB |
| Memory, the most it was | 90 MB | 105 MB |

By step, the building in one journey:

| | Featherline | Riverpod, dio, go_router, Material |
|---|---|---|
| Ten flings down the list, 900 frames each side | 0.80 s | 1.10 s |
| Opening a repository, three times | 0.07 s | 0.16 s |
| Going back, three times | 0.09 s | 0.16 s |

What can be said from them:

* **Size: 1.8 MB smaller, about a tenth.** This does not vary from run to
  run.
* **Start-up: no difference that can be told.** Featherline's median was
  5 ms lower and it was the faster of the two in six rounds of ten; the
  runs on each side spread over more than that.
* **Frames: Featherline was never late, and does less work.** In 6,347
  frames over three journeys, none took longer than 8.3 ms to build or to
  draw; the slowest took 5.3 ms. A frame took about a quarter less to
  build than on the other side, and the three runs on each side agree to
  within two parts in a hundred.
* **The other side hitched once a journey**, the first time a repository
  was opened: a frame of 12 to 22 ms to build and then one of about 30 ms
  to draw, in every run. Apart from that it was smooth too.
* Drawing costs the same on both sides; the difference is in building.
* **Memory: about a tenth less.** 9 MB less with the list on screen and
  15 MB less at the most, the same in each of three runs to within a
  megabyte or two. This is the whole app as the phone counts it, engine
  included, taken in a later run of three journeys whose frame times
  matched the ones above.

Two earlier sets of numbers stood on this page for a few hours and were
replaced. The first took one side's starts and then the other's, and
pointed to a slower start-up that was only the order. The second measured
frames while the test drew only the frames it pumped itself, a tenth of a
second apart in a fling, each building half a screen at once: fair
between the two sides, but not the frames a person gets, and it showed a
few frames over 8.3 ms that were the test's own doing.

What is still to do: an Android phone, and an older phone, where the same
work takes longer and differences show more.

## As a website

The Kites example, written out by `featherline_html` and served with gzip
from the same machine, in Chrome with the network and the processor held
back as its developer tools do. One run of each; the page is the shop's
front page on a phone-sized window, then a press on the Order tab.

| | First paint | Live | To the next page |
|---|---|---|---|
| Nothing held back | 0.08 s | 0.12 s | 0.12 s |
| Slow 4G, processor 4 times slower | 0.33 s | 1.29 s | 0.37 s |
| 3G, processor 4 times slower | 0.77 s | 2.85 s | 0.80 s |

*First paint* is when the page can be read: it is whole HTML, so this does
not wait for the script. *Live* is when presses and typing work: the
script is 449 KB, 142 KB as it travels, and that download is most of the
wait. *To the next page* is from the press to the next page being shown.

What a first visit costs to send: 155 KB in 4 requests, of which the page
is 14 KB and the script the rest.

Going to another page asks for `page.json`, a few hundred bytes beside
each page, in place of the page (14 KB), and asks as soon as the pointer
is on the link. Before that it took 0.62 s on the slow 4G row and 1.48 s
on the 3G row: both are about halved. What is left is one trip to the
server and the short fade.

These are one machine's numbers, from a server beside the browser. They
say what the page and its script cost; a real host adds its own distance.
Not measured: a phone's own browser, Safari and Firefox, and the
WebAssembly build.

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
| Frame times | A journey on the device in profile mode: sign in, fling the list down through ten pages and back, open a repository and come back three times. The phone draws every frame it would draw for a person (`benchmarkLive`); the test records how long each took to build and to draw, and which step it belonged to, summarized with Flutter's own `FrameTimingSummarizer`. |
| Memory | In the same run: what the system counts against the app, the engine included, with the list on screen, after the journey, and the most it ever was. |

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
* Memory is the whole app's, as the phone counts it. Most of it is the
  engine and what the system maps for any app; the difference between
  the two sides is what the packages and the screens add. Battery is not
  measured.

## Why it might be fast, which is not a measurement

A screen rebuilds only the parts that read a value that changed, and
there is no Material layer underneath. That is a reason to expect
something; the numbers above are what was found.
