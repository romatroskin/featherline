// A small program that keeps running, for the Quill test to connect to. It
// uses the parts of Featherline that need no Flutter.
import 'dart:async';

import 'package:featherline/core.dart';
import 'package:featherline/src/core/quill.dart' show quillCodeLoaded;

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

/// State further in: in a map behind a getter, and in objects in a list.
class Board {
  final Map<String, Cell<int>> _counts = {'open': state(3), 'closed': state(1)};

  Cell<int> get open => _counts['open']!;

  final List<Filters> tabs = [Filters()];
}

final board = Board();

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
  // What an app's root widget does at its start and after a hot reload.
  quillCodeLoaded();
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
    board.open();
  });
  // Keeps the program alive until the test ends it.
  Timer.periodic(const Duration(seconds: 1), (_) {});
}
