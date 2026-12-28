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

/// A type of the program's own, with a shape.
class const Roast(final String name, final int kilos);

final roastShape = shape<Roast>(Roast.new, {'name': (Roast r) => r.name, 'kilos': (Roast r) => r.kilos});
final favourite = state(const Roast('Kestrel', 22));

// Things that must not be printed.
final session = secret('token');
final tokenField = state('typed-but-private');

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
  await openSecretStore(MemoryStore());
  session.set('ghp_do_not_print_me');
  roastShape.toJson(favourite.peek());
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
