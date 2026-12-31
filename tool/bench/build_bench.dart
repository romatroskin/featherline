// What it costs to build rows: the same screens, built with whichever
// version of Featherline the package around this file depends on.
// tool/bench.sh puts it in a package for each version and runs it.
//
// It uses only what every version from 0.5 has, so that the versions can
// be compared: Page, Column, Row, Tile, Button, Text and state.
//
// What is counted (elements, render objects) is exact. The times are from
// a test run, with Flutter's checks on, so they are slower than an app's
// and only mean something next to each other, from the same machine.
import 'dart:convert';

import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' as fl;
import 'package:flutter_test/flutter_test.dart';

const int rows = 300;

final tick = state(0);

// Every row says the tick, so a change to it builds every row again.
Widget plainRows() => Page(title: 'Rows', [
  Column([
    for (int i = 0; i < rows; i++) Tile('Order ${1000 + i}, ${tick()}', subtitle: 'Kestrel, two bags', onTap: () {}),
  ]),
]);

Widget rowsWithEnds() => Page(title: 'Rows', [
  Column([
    for (int i = 0; i < rows; i++)
      Tile(
        'Order ${1000 + i}, ${tick()}',
        subtitle: 'Kestrel, two bags',
        leading: const Text('#'),
        trailing: Row([const Text(r'$88'), Button('Open', onTap: () {})]),
        onTap: () {},
      ),
  ]),
]);

Widget textAndButtons() => Page(title: 'Rows', [
  Column([
    for (int i = 0; i < rows; i++)
      Row([Text('Batch ${i + 1}, ${tick()}'), Button('Roast', onTap: () {}), Button('Skip', kind: ButtonKind.secondary, onTap: () {})]),
  ]),
]);

double median(List<int> micros) {
  final List<int> sorted = <int>[...micros]..sort();
  return sorted[sorted.length ~/ 2] / 1000;
}

void main() {
  final Map<String, Widget Function()> screens = <String, Widget Function()>{
    'tiles': plainRows,
    'tiles_with_ends': rowsWithEnds,
    'text_and_buttons': textAndButtons,
  };
  int made = 0;

  for (final MapEntry<String, Widget Function()> one in screens.entries) {
    testWidgets('bench ${one.key}', (WidgetTester tester) async {
      // Built from nothing, several times: the first is thrown away.
      final List<int> first = <int>[];
      for (int i = 0; i < 6; i++) {
        final home = screen('/bench${made++}', one.value);
        final Stopwatch watch = Stopwatch()..start();
        await tester.pumpWidget(App(home: home));
        watch.stop();
        if (i > 0) {
          first.add(watch.elapsedMicroseconds);
        }
        await tester.pump(const Duration(milliseconds: 400));
        if (i < 5) {
          await tester.pumpWidget(const fl.SizedBox());
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      expect(tester.takeException(), isNull);
      final int elements = tester.allElements.length;
      // Many widgets share one render object: each is counted once.
      final int renderObjects = tester.allRenderObjects.toSet().length;

      // Every row built again, many times: the first few are thrown away.
      final List<int> again = <int>[];
      for (int i = 0; i < 40; i++) {
        tick.set(tick.peek() + 1);
        final Stopwatch watch = Stopwatch()..start();
        await tester.pump();
        watch.stop();
        if (i >= 10) {
          again.add(watch.elapsedMicroseconds);
        }
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.textContaining(', ${tick.peek()}'), findsWidgets);

      // One line for tool/bench.sh to find.
      // ignore: avoid_print
      print(
        'BENCH ${jsonEncode(<String, Object>{'screen': one.key, 'rows': rows, 'elements': elements, 'render_objects': renderObjects, 'first_build_ms': median(first), 'rebuild_ms': median(again)})}',
      );
    });
  }
}
