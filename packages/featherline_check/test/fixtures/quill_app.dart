// A small program that keeps running, for the Quill test to connect to. It
// uses the parts of Featherline that need no Flutter.
import 'dart:async';

import 'package:featherline/core.dart';

enum Period { day, week, month }

final count = state(2);
final period = state(Period.week);
final doubled = computed(() => count() * 2);
final neverRead = state('untouched');

/// State grouped in a class of the program's own.
class Filters {
  final query = state('heron');
  final onlyDark = state(false);
}

final filters = Filters();

// Not state, and never read: Quill has no business with these.
final plainList = <int>[1, 2, 3];
const motto = 'Roast slowly';

final server = api('https://example.test');
final sample = stub({
  'GET /roasts': (call) => const Reply(200, [
    {'name': 'Night Heron', 'kilos': 38},
    {'name': 'Kestrel', 'kilos': 22},
  ]),
});
final roasts = resource<Object?>(() => server.get<Object?>('/roasts'));
final broken = resource<Object?>(() => server.get<Object?>('/missing'));

Future<void> main() async {
  await openStore(MemoryStore());
  server.use(sample.answer);
  effect(() {
    count();
    period();
    doubled();
    roasts();
    broken();
    filters.query();
  });
  // Keeps the program alive until the test ends it.
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
