import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:featherline/core.dart';

Future<void> tick([int ms = 0]) => Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  group('state', () {
    test('reads and writes', () {
      final count = state(0);
      expect(count(), 0);
      count.set(2);
      count.update((n) => n + 1);
      expect(count(), 3);
      count.value = 9;
      expect(count.value, 9);
    });

    test('equal writes do not notify', () {
      final name = state('a');
      var runs = 0;
      final e = effect(() {
        name();
        runs++;
      });
      name.set('a');
      expect(runs, 1);
      name.set('b');
      expect(runs, 2);
      e.dispose();
    });
  });

  group('computed', () {
    test('is lazy and cached', () {
      final a = state(1);
      final b = state(2);
      var computes = 0;
      final sum = computed(() {
        computes++;
        return a() + b();
      });
      expect(computes, 0);
      expect(sum(), 3);
      expect(sum(), 3);
      expect(computes, 1);
      a.set(10);
      expect(computes, 1);
      expect(sum(), 12);
      expect(computes, 2);
    });

    test('chains through other computed values', () {
      final a = state(2);
      final doubled = computed(() => a() * 2);
      final plusOne = computed(() => doubled() + 1);
      expect(plusOne(), 5);
      a.set(5);
      expect(plusOne(), 11);
    });

    test('drops dependencies it no longer reads', () {
      final useA = state(true);
      final a = state('a');
      final b = state('b');
      var computes = 0;
      final picked = computed(() {
        computes++;
        return useA() ? a() : b();
      });
      expect(picked(), 'a');
      useA.set(false);
      expect(picked(), 'b');
      final before = computes;
      a.set('changed');
      expect(picked(), 'b');
      expect(computes, before);
    });

    test('reports a cycle', () {
      late final Computed<int> loop;
      loop = computed(() => loop() + 1);
      expect(() => loop(), throwsStateError);
    });
  });

  group('effect', () {
    test('runs now and on change, stops when disposed', () {
      final count = state(0);
      final seen = <int>[];
      final e = effect(() => seen.add(count()));
      count.set(1);
      count.set(2);
      e.dispose();
      count.set(3);
      expect(seen, [0, 1, 2]);
    });

    test('follows computed values', () {
      final a = state(1);
      final even = computed(() => a().isEven);
      final seen = <bool>[];
      final e = effect(() => seen.add(even()));
      a.set(2);
      expect(seen, [false, true]);
      e.dispose();
    });

    test('batch runs effects once', () {
      final a = state(0);
      final b = state(0);
      var runs = 0;
      final e = effect(() {
        a();
        b();
        runs++;
      });
      batch(() {
        a.set(1);
        b.set(1);
        a.set(2);
      });
      expect(runs, 2);
      e.dispose();
    });

    test('untracked and peek do not subscribe', () {
      final a = state(0);
      final b = state(0);
      var runs = 0;
      final e = effect(() {
        untracked(() => a());
        b.peek();
        runs++;
      });
      a.set(1);
      b.set(1);
      expect(runs, 1);
      e.dispose();
    });

    test('an effect may write other state', () {
      final input = state(1);
      final output = state(0);
      final e = effect(() => output.set(input() * 10));
      expect(output(), 10);
      input.set(4);
      expect(output(), 40);
      e.dispose();
    });

    test('a self-feeding effect is reported instead of hanging', () {
      final n = state(0);
      expect(() => effect(() => n.set(n() + 1)), throwsStateError);
    });
  });

  group('tracker', () {
    test('fires once per track call', () {
      final a = state(0);
      var fired = 0;
      final tracker = Tracker(() => fired++);
      expect(tracker.track(() => a() + 1), 1);
      a.set(1);
      a.set(2);
      expect(fired, 1);
      tracker.track(() => a());
      a.set(3);
      expect(fired, 2);
      tracker.dispose();
      a.set(4);
      expect(fired, 2);
    });
  });

  group('resource', () {
    test('starts on first read and becomes ready', () async {
      var calls = 0;
      final r = resource(() async {
        calls++;
        return 42;
      });
      expect(calls, 0);
      expect(r(), isA<Loading<int>>());
      expect(calls, 1);
      await tick();
      expect(r(), isA<Ready<int>>());
      expect(r.data, 42);
      expect(r.isLoading, false);
      r.dispose();
    });

    test('reports failure, including a synchronous throw', () async {
      final r = resource<int>(() => throw StateError('boom'));
      r();
      await tick();
      expect(r(), isA<Failed<int>>());
      expect(r.error, isA<StateError>());
      expect(r().hasData, false);
      r.dispose();
    });

    test('reload keeps the old value visible and shares one fetch', () async {
      var calls = 0;
      final gate = <Completer<int>>[];
      final r = resource(() {
        calls++;
        final c = Completer<int>();
        gate.add(c);
        return c.future;
      });
      r();
      gate[0].complete(1);
      await tick();
      expect(r.data, 1);

      final first = r.reload();
      final second = r.reload();
      expect(calls, 2);
      expect(identical(first, second), true);
      expect(r(), isA<Loading<int>>());
      expect(r.data, 1);
      gate[1].complete(2);
      await first;
      expect(r.data, 2);
      r.dispose();
    });

    test('a failed reload keeps the last good value', () async {
      var fail = false;
      final r = resource(() async => fail ? throw 'offline' : 7);
      r();
      await tick();
      fail = true;
      await r.reload();
      expect(r(), isA<Failed<int>>());
      expect(r.data, 7);
      expect(r.error, 'offline');
      r.dispose();
    });

    test('refetches when state read by the fetch changes; latest wins', () async {
      final query = state('a');
      final gates = <String, Completer<String>>{};
      final r = resource(() {
        final q = query();
        return (gates[q] = Completer<String>()).future;
      });
      r();
      query.set('b');
      expect(gates.keys.toList(), ['a', 'b']);
      gates['b']!.complete('result b');
      await tick();
      gates['a']!.complete('result a (late)');
      await tick();
      expect(r.data, 'result b');
      r.dispose();
    });

    test('retries before failing', () async {
      var calls = 0;
      final r = resource(
        () async => ++calls < 3 ? throw 'flaky' : 'ok',
        retries: 2,
        retryDelay: const Duration(milliseconds: 1),
      );
      r();
      await tick(30);
      expect(calls, 3);
      expect(r.data, 'ok');
      r.dispose();
    });

    test('mutate and set change the value locally', () async {
      final r = resource(() async => <int>[1, 2]);
      r.mutate((l) => [...l, 99]);
      expect(r.peek(), isA<Loading<List<int>>>());
      r();
      await tick();
      r.mutate((l) => [...l, 3]);
      expect(r.data, [1, 2, 3]);
      r.set([]);
      expect(r.data, isEmpty);
      r.dispose();
    });

    test('goes stale and refreshes in the background', () async {
      var now = DateTime(2026);
      var calls = 0;
      final r = resource(() async => ++calls, staleAfter: const Duration(minutes: 5), now: () => now);
      r();
      await tick();
      expect(r.data, 1);
      now = now.add(const Duration(minutes: 4));
      r();
      await tick();
      expect(calls, 1);
      now = now.add(const Duration(minutes: 2));
      expect(r.data, 1);
      await tick();
      await tick();
      expect(calls, 2);
      expect(r.data, 2);
      r.dispose();
    });

    test('effects see resource changes', () async {
      final r = resource(() async => 'x');
      final seen = <String>[];
      final e = effect(() => seen.add(r().runtimeType.toString()));
      await tick();
      expect(seen, ['Loading<String>', 'Ready<String>']);
      e.dispose();
      r.dispose();
    });

    test('overrides show a state without fetching, then restore', () async {
      var calls = 0;
      final r = resource(() async {
        calls++;
        return <String>['real'];
      });
      final empty = r.withData([]);
      empty.apply();
      expect(r.data, isEmpty);
      await tick();
      expect(calls, 0);
      empty.restore();

      final failing = r.failing('nope');
      failing.apply();
      expect(r.error, 'nope');
      failing.restore();

      final pending = r.pending();
      pending.apply();
      expect(r.isLoading, true);
      pending.restore();
      expect(calls, 0);

      expect(r(), isA<Loading<List<String>>>());
      await tick();
      expect(r.data, ['real']);
      expect(calls, 1);
      r.dispose();
    });

    test('state overrides restore the old value', () {
      final q = state('typed');
      final o = q.withValue('example');
      o.apply();
      expect(q(), 'example');
      o.restore();
      expect(q(), 'typed');
    });
  });

  group('forms', () {
    test('rules', () {
      expect(required()(''), 'Required');
      expect(required()('  '), 'Required');
      expect(required('Name it')(''), 'Name it');
      expect(required()('x'), null);
      expect(minLength(3)(''), null);
      expect(minLength(3)('ab'), isNotNull);
      expect(minLength(3)('abc'), null);
      expect(maxLength(2)('abc'), isNotNull);
      expect(validEmail()(''), null);
      expect(validEmail()('a@b.co'), null);
      expect(validEmail()('a@b'), isNotNull);
      expect(validEmail()('a b@c.d'), isNotNull);
      expect(pattern(RegExp(r'^\d+$'), 'Digits only')('12a'), 'Digits only');
      expect(rule<int>((n) => n >= 18, 'Too young')(17), 'Too young');
      expect(rule<int>((n) => n >= 18, 'Too young')(18), null);
    });

    test('a field knows its problem but shows it only once touched', () {
      final title = field('', [required(), maxLength(5)]);
      expect(title.problem, 'Required');
      expect(title.isValid, false);
      expect(title.error, null);
      title.touch();
      expect(title.error, 'Required');
      title.set('much too long');
      expect(title.error, 'Use at most 5 characters');
      title.set('fine');
      expect(title.error, null);
      expect(title.isValid, true);
      expect(title.isDirty, true);
      title.reset();
      expect(title(), '');
      expect(title.isTouched, false);
      expect(title.error, null);
    });

    test('a field is state: effects follow its value and its error', () {
      final name = field('', [required()]);
      final seen = <String?>[];
      final e = effect(() => seen.add(name.error));
      name.touch();
      name.set('x');
      expect(seen, [null, 'Required', null]);
      e.dispose();
    });

    test('submit shows errors and does not run while invalid', () async {
      final title = field('', [required()]);
      var runs = 0;
      final f = form([title], submit: () async => runs++);
      expect(await f.submit(), false);
      expect(runs, 0);
      expect(title.error, 'Required');
      title.set('ok');
      expect(await f.submit(), true);
      expect(runs, 1);
    });

    test('submit cannot run twice at once and disables its action', () async {
      final gate = Completer<void>();
      var runs = 0;
      final f = form(
        [field('x')],
        submit: () {
          runs++;
          return gate.future;
        },
      );
      expect(f.action, isNotNull);
      final first = f.submit();
      expect(f.isSubmitting, true);
      expect(f.action, null);
      expect(await f.submit(), false);
      gate.complete();
      expect(await first, true);
      expect(runs, 1);
      expect(f.isSubmitting, false);
      expect(f.action, isNotNull);
    });

    test('a failed submit is reported and can be retried', () async {
      var fail = true;
      final f = form(
        [field('x')],
        submit: () async {
          if (fail) throw 'server said no';
        },
      );
      expect(await f.submit(), false);
      expect(f.submitError, 'server said no');
      expect(f.isSubmitting, false);
      fail = false;
      expect(await f.submit(), true);
      expect(f.submitError, null);
    });

    test('reset and overrides', () {
      final a = field('', [required()]);
      final b = field(false);
      final f = form([a, b], submit: () async {});
      a.set('hello');
      b.set(true);
      expect(f.isDirty, true);
      f.reset();
      expect(a(), '');
      expect(b(), false);
      expect(f.isDirty, false);

      final shown = a.touchedWith('');
      shown.apply();
      expect(a.error, 'Required');
      shown.restore();
      expect(a.error, null);
      expect(a.isTouched, false);
    });
  });

  group('paged', () {
    Paged<int, int> numbers({int pages = 3, List<int>? calls, bool Function(int page)? fail}) {
      return paged((int? cursor) async {
        final page = cursor ?? 1;
        calls?.add(page);
        if (fail?.call(page) ?? false) throw 'page $page failed';
        return Chunk([page * 10, page * 10 + 1], next: page < pages ? page + 1 : null);
      });
    }

    test('loads the first page on first read', () async {
      final calls = <int>[];
      final p = numbers(calls: calls);
      expect(calls, isEmpty);
      expect(p(), isA<Loading<List<int>>>());
      await tick();
      expect(p.data, [10, 11]);
      expect(p.hasMore, true);
      expect(calls, [1]);
      p.dispose();
    });

    test('loadMore appends until the last page, then does nothing', () async {
      final calls = <int>[];
      final p = numbers(pages: 2, calls: calls);
      p();
      await tick();
      await p.loadMore();
      expect(p.data, [10, 11, 20, 21]);
      expect(p.hasMore, false);
      await p.loadMore();
      expect(calls, [1, 2]);
      p.dispose();
    });

    test('loadMore calls made together share one fetch', () async {
      final calls = <int>[];
      final p = numbers(calls: calls);
      p();
      await tick();
      final a = p.loadMore();
      final b = p.loadMore();
      expect(identical(a, b), true);
      expect(p.isLoadingMore, true);
      await a;
      expect(p.isLoadingMore, false);
      expect(calls, [1, 2]);
      p.dispose();
    });

    test('loadMore before the first page arrives does nothing', () async {
      final calls = <int>[];
      final p = numbers(calls: calls);
      p();
      await p.loadMore();
      expect(calls, [1]);
      await tick();
      p.dispose();
    });

    test('a failed loadMore keeps the items and can be retried', () async {
      var failing = true;
      final p = numbers(fail: (page) => page == 2 && failing);
      p();
      await tick();
      await p.loadMore();
      expect(p.moreError, 'page 2 failed');
      expect(p.data, [10, 11]);
      expect(p.hasMore, true);
      failing = false;
      await p.loadMore();
      expect(p.moreError, null);
      expect(p.data, [10, 11, 20, 21]);
      p.dispose();
    });

    test('reload starts over and keeps items visible meanwhile', () async {
      final calls = <int>[];
      final p = numbers(calls: calls);
      p();
      await tick();
      await p.loadMore();
      final reloading = p.reload();
      expect(p(), isA<Loading<List<int>>>());
      expect(p.data, [10, 11, 20, 21]);
      await reloading;
      expect(p.data, [10, 11]);
      expect(p.hasMore, true);
      expect(calls, [1, 2, 1]);
      p.dispose();
    });

    test('a failed first page is reported', () async {
      final p = numbers(fail: (page) => page == 1);
      p();
      await tick();
      expect(p(), isA<Failed<List<int>>>());
      expect(p.error, 'page 1 failed');
      p.dispose();
    });

    test('starts over when state read by the fetch changes', () async {
      final filter = state('a');
      final p = paged((int? cursor) {
        final f = filter();
        return Future.value(Chunk(['$f${cursor ?? 1}'], next: (cursor ?? 1) + 1));
      });
      p();
      await tick();
      await p.loadMore();
      expect(p.data, ['a1', 'a2']);
      filter.set('b');
      await tick();
      expect(p.data, ['b1']);
      p.dispose();
    });

    test('a page that arrives after a reload is dropped', () async {
      final gates = <Completer<Chunk<String>>>[];
      final p = paged((int? cursor) {
        final c = Completer<Chunk<String>>();
        gates.add(c);
        return c.future;
      });
      p();
      gates[0].complete(const Chunk(['first'], next: 2));
      await tick();
      final more = p.loadMore();
      final again = p.reload();
      gates[2].complete(const Chunk(['fresh'], next: 2));
      await again;
      gates[1].complete(const Chunk(['stale page two'], next: 3));
      await more;
      await tick();
      expect(p.data, ['fresh']);
      p.dispose();
    });

    test('mutate and overrides', () async {
      var calls = 0;
      final p = paged((int? cursor) async {
        calls++;
        return const Chunk(['real'], next: null);
      });
      final shown = p.withData(['x', 'y'], hasMore: true);
      shown.apply();
      expect(p.data, ['x', 'y']);
      expect(p.hasMore, true);
      await p.loadMore();
      shown.restore();

      final more = p.loadingMore(['x']);
      more.apply();
      expect(p.isLoadingMore, true);
      more.restore();

      final broken = p.failingMore(['x'], 'nope');
      broken.apply();
      expect(p.moreError, 'nope');
      broken.restore();
      expect(calls, 0);

      p();
      await tick();
      p.mutate((items) => [...items, 'local']);
      expect(p.data, ['real', 'local']);
      expect(calls, 1);
      p.dispose();
    });
  });

  group('journal', () {
    test('rollback undoes every change made while open', () {
      final a = state(1);
      final b = state('x');
      final title = field('', [required()]);
      final doubled = computed(() => a() * 2);
      expect(doubled(), 2);

      final journal = openJournal();
      a.set(2);
      a.set(3);
      b.set('y');
      title.set('typed');
      title.touch();
      expect(doubled(), 6);
      journal.rollback();

      expect(a(), 1);
      expect(b(), 'x');
      expect(title(), '');
      expect(title.isTouched, false);
      expect(doubled(), 2);
    });

    test('changes after rollback are kept, and rollback is safe to repeat', () {
      final a = state(1);
      final journal = openJournal();
      a.set(2);
      journal.rollback();
      a.set(5);
      journal.rollback();
      expect(a(), 5);
    });

    test('observers are told about the rollback', () {
      final a = state(1);
      final seen = <int>[];
      final e = effect(() => seen.add(a()));
      final journal = openJournal();
      a.set(2);
      journal.rollback();
      expect(seen, [1, 2, 1]);
      e.dispose();
    });

    test('a resource changed during a journal goes back to its earlier state', () async {
      final r = resource(() async => <int>[1]);
      final shown = r.withData([7, 8]);
      final journal = openJournal();
      shown.apply();
      r.mutate((l) => [...l, 9]);
      expect(r.data, [7, 8, 9]);
      shown.restore();
      journal.rollback();
      expect(r.peek(), isA<Loading<List<int>>>());
      r.dispose();
    });
  });

  group('languages', () {
    test('resolve by exact tag, then language, then fallback', () {
      final hello = localized({'en': 'Hello', 'es': 'Hola', 'es-MX': 'Qué onda', 'pt_BR': 'Oi'});
      expect(hello.resolve('en'), 'Hello');
      expect(hello.resolve('en-GB'), 'Hello');
      expect(hello.resolve('es'), 'Hola');
      expect(hello.resolve('es-AR'), 'Hola');
      expect(hello.resolve('es_MX'), 'Qué onda');
      expect(hello.resolve('ES-mx'), 'Qué onda');
      expect(hello.resolve('pt-BR'), 'Oi');
      expect(hello.resolve('fr'), 'Hello');
      expect(hello.locales.toSet(), {'en', 'es', 'es-mx', 'pt-br'});
    });

    test('a missing fallback is reported when declared', () {
      expect(() => localized({'es': 'Hola'}), throwsArgumentError);
      expect(localized({'es': 'Hola'}, fallback: 'es').resolve('en'), 'Hola');
    });

    test('follows the device until the app picks a language, and back', () {
      final journal = openJournal();
      final hello = localized({'en': 'Hello', 'es': 'Hola', 'fr': 'Salut'});
      setSystemLocale('fr-FR');
      expect(currentLocale(), 'fr-FR');
      expect(hello(), 'Salut');
      setLocale('es');
      expect(chosenLocale(), 'es');
      expect(hello(), 'Hola');
      setSystemLocale('en-US');
      expect(hello(), 'Hola');
      setLocale(null);
      expect(hello(), 'Hello');
      journal.rollback();
    });

    test('whatever reads a localized value updates when the language changes', () {
      final journal = openJournal();
      setSystemLocale('en');
      final texts = localized({
        'en': (String title, String Function(int) left) => (title, left),
        'es': (String title, String Function(int) left) => (title, left),
      });
      expect(texts.locales.length, 2);

      final left = localized<String Function(int)>({
        'en': (n) => n == 1 ? '1 left' : '$n left',
        'es': (n) => n == 1 ? 'Queda 1' : 'Quedan $n',
      });
      final seen = <String>[];
      final e = effect(() => seen.add(left()(2)));
      setLocale('es');
      setLocale('es');
      setLocale(null);
      expect(seen, ['2 left', 'Quedan 2', '2 left']);
      e.dispose();
      journal.rollback();
    });

    test('built-in rule messages follow the language', () {
      final journal = openJournal();
      setSystemLocale('en');
      final name = field('', [required(), minLength(3)]);
      expect(name.problem, 'Required');
      setLocale('es');
      expect(name.problem, 'Obligatorio');
      name.set('ab');
      expect(name.problem, 'Usa al menos 3 caracteres');
      // One of the four added later.
      setLocale('fr');
      expect(name.problem, 'Utilisez au moins 3 caractères');
      // A language with no texts of its own: English.
      setLocale('nl');
      expect(name.problem, 'Use at least 3 characters');
      expect(required('Name it')(''), 'Name it');
      journal.rollback();
    });

    test('right-to-left languages', () {
      expect(isRightToLeft('ar'), true);
      expect(isRightToLeft('he-IL'), true);
      expect(isRightToLeft('fa_IR'), true);
      expect(isRightToLeft('en'), false);
      expect(isRightToLeft('es-MX'), false);
    });
  });

  group('formatting', () {
    // Some languages separate parts with non-breaking spaces, and which kind
    // has changed between versions of the formatting data.
    String plain(String s) => s.replaceAll('\u00a0', ' ').replaceAll('\u202f', ' ');
    final day = DateTime(2026, 12, 25, 14, 5);

    test('dates follow the language and the chosen style', () {
      final journal = openJournal();
      setLocale('en');
      expect(formatDate(day), 'Dec 25, 2026');
      expect(formatDate(day, style: .short), '12/25/2026');
      expect(formatDate(day, style: .long), 'December 25, 2026');
      expect(formatDate(day, style: .full), 'Friday, December 25, 2026');
      setLocale('en-GB');
      expect(formatDate(day, style: .short), '25/12/2026');
      setLocale('es');
      expect(formatDate(day, style: .long), '25 de diciembre de 2026');
      expect(formatDate(day, style: .full), startsWith('viernes'));
      journal.rollback();
    });

    test('times use 12 or 24 hours as the language prefers', () {
      final journal = openJournal();
      setLocale('en');
      expect(plain(formatTime(day)), '2:05 PM');
      setLocale('es');
      expect(formatTime(day), '14:05');
      setLocale('en');
      expect(plain(formatDateTime(day)), 'Dec 25, 2026 2:05 PM');
      journal.rollback();
    });

    test('numbers use the grouping and decimal marks of the place', () {
      final journal = openJournal();
      setLocale('en');
      expect(formatNumber(1234567.891), '1,234,567.891');
      expect(formatNumber(3, decimals: 2), '3.00');
      expect(formatPercent(0.256), '26%');
      expect(formatCompact(1234567), '1.23M');
      setLocale('es');
      expect(formatNumber(1234567.891), '1.234.567,891');
      expect(formatNumber(3, decimals: 2), '3,00');
      // Mexico writes numbers the other way round from Spain.
      setLocale('es-MX');
      expect(formatNumber(1234567.891), '1,234,567.891');
      journal.rollback();
    });

    test('money is written the way the language writes it', () {
      final journal = openJournal();
      setLocale('en');
      expect(formatMoney(1234.5, 'USD'), r'$1,234.50');
      expect(formatMoney(1234.5, 'EUR'), '€1,234.50');
      setLocale('es');
      expect(plain(formatMoney(1234.5, 'EUR')), '1.234,50 €');
      journal.rollback();
    });

    test('a language without formatting data falls back to English', () {
      final journal = openJournal();
      setLocale('xx');
      expect(formatDate(day), 'Dec 25, 2026');
      expect(formatNumber(1234.5), '1,234.5');
      journal.rollback();
    });

    test('formatted values update when the language changes', () {
      final journal = openJournal();
      setLocale('en');
      final seen = <String>[];
      final e = effect(() => seen.add(formatNumber(1234.5)));
      setLocale('es');
      expect(seen, ['1,234.5', '1.234,5']);
      e.dispose();
      journal.rollback();
    });
  });

  group('saved state', () {
    test('whenSaved waits until what was saved has reached the store', () async {
      final _SlowStore slow = _SlowStore();
      useStore(slow);
      addTearDown(() => useStore(MemoryStore()));
      final note = stored('t.slow', '');
      note.set('kept');
      // Saved in the app at once, on its way to the store.
      expect(note(), 'kept');
      expect(slow.contents, isEmpty);
      await whenSaved();
      expect(slow.contents['t.slow'], '"kept"');
      // With nothing on its way, there is nothing to wait for.
      await whenSaved();
    });

    test('starts from what the store holds, and saves changes', () async {
      final store = MemoryStore({'t.count': '5'});
      await openStore(store);
      final count = stored('t.count', 0);
      expect(count(), 5);
      count.set(6);
      expect(store.read('t.count'), '6');
      count.update((n) => n + 1);
      expect(store.read('t.count'), '7');
      // Writing the same value again saves nothing new.
      store.contents['t.count'] = 'sentinel';
      count.set(7);
      expect(store.read('t.count'), 'sentinel');
    });

    test('uses the starting value when nothing was saved', () async {
      await openStore(MemoryStore());
      final name = stored('t.name', 'guest');
      expect(name(), 'guest');
      expect(activeStore.read('t.name'), null);
    });

    test('state created before the store opens is filled in when it does', () async {
      await openStore(MemoryStore());
      final theme = stored('t.theme', 'system');
      final seen = <String>[];
      final e = effect(() => seen.add(theme()));
      await openStore(MemoryStore({'t.theme': '"dark"'}));
      expect(theme(), 'dark');
      expect(seen, ['system', 'dark']);
      // A store without the value puts it back to where it starts.
      await openStore(MemoryStore());
      expect(theme(), 'system');
      e.dispose();
    });

    test('custom types go through toJson and fromJson', () async {
      final store = MemoryStore({'t.recent': '["a","b"]', 't.point': '{"x":1,"y":2}'});
      await openStore(store);
      final recent = stored<List<String>>(
        't.recent',
        const [],
        fromJson: (json) => (json as List<Object?>).cast<String>(),
      );
      expect(recent(), ['a', 'b']);
      recent.set(['a', 'b', 'c']);
      expect(store.read('t.recent'), '["a","b","c"]');

      final point = stored<(int, int)>(
        't.point',
        (0, 0),
        toJson: (p) => {'x': p.$1, 'y': p.$2},
        fromJson: (json) {
          final map = json as Map<String, Object?>;
          return (map['x']! as int, map['y']! as int);
        },
      );
      expect(point(), (1, 2));
      point.set((3, 4));
      expect(store.read('t.point'), '{"x":3,"y":4}');
    });

    test('a saved value that cannot be read falls back to the starting value', () async {
      await openStore(MemoryStore({'t.bad': 'not json at all', 't.shape': '"text"'}));
      expect(stored('t.bad', 1)(), 1);
      expect(stored('t.shape', 2)(), 2);
    });

    test('clear forgets the saved value', () async {
      final store = MemoryStore({'t.flag': 'true'});
      await openStore(store);
      final flag = stored('t.flag', false);
      expect(flag(), true);
      flag.clear();
      expect(flag(), false);
      expect(store.read('t.flag'), null);
    });

    test('the same key gives the same state, and one type only', () async {
      await openStore(MemoryStore());
      final a = stored('t.same', 1);
      final b = stored('t.same', 99);
      expect(identical(a, b), true);
      expect(() => stored('t.same', 'text'), throwsStateError);
    });

    test('changes inside a journal are not saved', () async {
      final store = MemoryStore();
      await openStore(store);
      final draft = stored('t.draft', '');
      final journal = openJournal();
      draft.set('from a preview');
      expect(draft(), 'from a preview');
      expect(store.read('t.draft'), null);
      journal.rollback();
      expect(draft(), '');
      draft.set('real');
      expect(store.read('t.draft'), '"real"');
    });

    test('a store that fails to open falls back to memory', () async {
      final opened = await openStore(_BrokenStore());
      expect(opened, false);
      expect(storeError(), isA<StateError>());
      final n = stored('t.fallback', 1);
      n.set(2);
      expect(activeStore, isA<MemoryStore>());
      expect(activeStore.read('t.fallback'), '2');
    });
  });

  group('secrets', () {
    test('are saved in their own store and restored from it', () async {
      final plain = MemoryStore();
      final vault = MemoryStore({'t.token': '"abc"'});
      await openStore(plain);
      await openSecretStore(vault);
      final token = secret('t.token');
      expect(token(), 'abc');
      token.set('xyz');
      expect(vault.read('t.token'), '"xyz"');
      expect(plain.read('t.token'), null);
      expect(identical(secret('t.token'), token), true);
    });

    test('clear signs out, and state that reads it reacts', () async {
      final vault = MemoryStore({'t.session': '"s1"'});
      await openSecretStore(vault);
      final session = secret('t.session');
      final signedIn = computed(() => session() != null);
      expect(signedIn(), true);
      session.clear();
      expect(signedIn(), false);
      expect(vault.read('t.session'), null);
    });

    test('a secret and saved state may share a name without clashing', () async {
      await openStore(MemoryStore());
      await openSecretStore(MemoryStore());
      final a = stored('t.shared', 1);
      final b = secret('t.shared');
      a.set(2);
      b.set('two');
      expect(activeStore.read('t.shared'), '2');
      expect(activeSecretStore.read('t.shared'), '"two"');
    });

    test('changes inside a journal are not saved', () async {
      final vault = MemoryStore();
      await openSecretStore(vault);
      final pin = secret('t.pin');
      final journal = openJournal();
      pin.set('1234');
      expect(vault.read('t.pin'), null);
      journal.rollback();
      expect(pin(), null);
    });
  });

  group('permissions', () {
    test('start unknown, then report what the system says', () async {
      await usePermissions(MemoryPermissions(initial: {PermissionKind.contacts: Access.granted}));
      final contacts = permission(PermissionKind.contacts);
      expect(contacts(), Access.unknown);
      await Future<void>.delayed(Duration.zero);
      expect(contacts(), Access.granted);
      expect(contacts.allowed, true);
      expect(identical(permission(PermissionKind.contacts), contacts), true);
    });

    test('asking gives the answer and state that reads it reacts', () async {
      final gate = MemoryPermissions(answers: {PermissionKind.microphone: Access.blocked});
      await usePermissions(gate);
      final camera = permission(PermissionKind.camera);
      final microphone = permission(PermissionKind.microphone);
      await refreshPermissions();
      expect(camera(), Access.denied);
      final canScan = computed(() => camera.allowed);
      expect(canScan(), false);
      expect(await camera.request(), Access.granted);
      expect(canScan(), true);
      expect(await microphone.request(), Access.blocked);
      expect(microphone.allowed, false);
      expect(gate.asked, [PermissionKind.camera, PermissionKind.microphone]);
      await microphone.openSettings();
      expect(gate.settingsOpened, 1);
    });

    test('a refresh picks up a change made in the system settings', () async {
      final photos = permission(PermissionKind.photos);
      await usePermissions(MemoryPermissions());
      expect(photos(), Access.denied);
      await usePermissions(MemoryPermissions(initial: {PermissionKind.photos: Access.limited}));
      expect(photos(), Access.limited);
      expect(photos.allowed, true);
    });

    test('something blocked is not asked about again', () async {
      await usePermissions(MemoryPermissions(initial: {PermissionKind.calendar: Access.blocked}));
      final calendar = permission(PermissionKind.calendar);
      await refreshPermissions();
      expect(await calendar.request(), Access.blocked);
    });

    test('a value set for an example is not replaced by a refresh', () async {
      await usePermissions(MemoryPermissions());
      final bluetooth = permission(PermissionKind.bluetooth);
      await refreshPermissions();
      final journal = openJournal();
      bluetooth.set(Access.blocked);
      await refreshPermissions();
      expect(bluetooth(), Access.blocked);
      journal.rollback();
      expect(bluetooth(), Access.denied);
    });
  });

  group('saved state errors', () {
    test('a failed write is reported, and the value still changes', () async {
      storeError.set(null);
      await openStore(_FullStore());
      final n = stored('t.full', 1);
      n.set(2);
      await Future<void>.delayed(Duration.zero);
      expect(n(), 2);
      expect(storeError(), isA<StateError>());
      await openStore(MemoryStore());
    });
  });

  group('routes', () {
    test('match and fill', () {
      final p = RoutePattern('/todos/:id');
      expect(p.parameters, ['id']);
      expect(p.match('/todos/7'), {'id': '7'});
      expect(p.match('/todos/7?tab=notes'), {'id': '7'});
      expect(p.match('/todos'), null);
      expect(p.match('/users/7'), null);
      expect(p.fill({'id': 'a b'}), '/todos/a%20b');
      expect(RoutePattern('/').match('/'), <String, String>{});
      expect(RoutePattern('/').fill({}), '/');
      expect(() => p.fill({}), throwsArgumentError);
    });

    test('parse arguments by type', () {
      expect(parseArgument<int>('12'), 12);
      expect(parseArgument<String>('x'), 'x');
      expect(parseArgument<double>('1.5'), 1.5);
      expect(parseArgument<bool>('true'), true);
      expect(() => parseArgument<int>('abc'), throwsFormatException);
      expect(() => parseArgument<Duration>('1'), throwsArgumentError);
    });
  });

  group('contrast', () {
    test('matches WCAG reference values', () {
      expect(contrastRatio(0xFF000000, 0xFFFFFFFF), closeTo(21, 0.01));
      expect(contrastRatio(0xFFFFFFFF, 0xFFFFFFFF), closeTo(1, 0.001));
      expect(contrastRatio(0xFF767676, 0xFFFFFFFF), closeTo(4.54, 0.01));
    });
  });
}

class _BrokenStore implements Store {
  @override
  Future<void> load() async => throw StateError('no storage on this device');

  @override
  String? read(String key) => null;

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> delete(String key) async {}
}

class _FullStore extends MemoryStore {
  @override
  Future<void> write(String key, String value) async => throw StateError('disk full');
}

/// A store whose writes take a moment, as a disk's do.
class _SlowStore extends MemoryStore {
  @override
  Future<void> write(String key, String value) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    contents[key] = value;
  }
}
