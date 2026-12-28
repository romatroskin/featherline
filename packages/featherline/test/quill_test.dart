import 'dart:convert';

import 'package:featherline/core.dart';
import 'package:featherline/src/core/quill.dart';
import 'package:flutter_test/flutter_test.dart';

enum Period { day, week }

class const Roast(final String name, final int kilos) {
  @override
  String toString() => 'Roast($name, $kilos)';
}

Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  setUp(() async {
    await openStore(MemoryStore());
    quillClearCalls();
  });

  Map<String, Object?> described(Object? thing) => jsonDecode(quillDescribe(thing))! as Map<String, Object?>;

  test('state is described with its value', () {
    expect(described(state(3)), {'kind': 'state', 'value': 3});
    expect(described(state(Period.week)), {'kind': 'state', 'value': 'week'});
    expect(described(state(DateTime(2027, 1, 2))), {'kind': 'state', 'value': '2027-01-02T00:00:00.000'});
    expect(described(state(const Roast('Kestrel', 22))), {'kind': 'state', 'value': 'Roast(Kestrel, 22)'});
  });

  test('a computed value is worked out, and one that throws says so', () {
    final count = state(4);
    expect(described(computed(() => count() * 2)), {'kind': 'computed', 'value': 8});
    final Map<String, Object?> broken = described(computed<int>(() => throw StateError('no')));
    expect(broken['kind'], 'computed');
    expect(broken['error'], contains('no'));
  });

  test('stored state names its key, and a field its error', () {
    expect(described(stored('volume', 7)), {'kind': 'stored', 'key': 'volume', 'value': 7});
    final title = field<String>('', [(String v) => v.isEmpty ? 'Give it a title' : null]);
    expect(described(title), {'kind': 'field', 'value': '', 'error': null});
    title.touchedWith('').apply();
    expect(described(title)['error'], 'Give it a title');
  });

  test('describing a resource does not start its fetch', () async {
    var fetched = 0;
    final roasts = resource<List<String>>(() async {
      fetched++;
      return ['Kestrel'];
    });
    expect(described(roasts), {'kind': 'resource', 'status': 'loading'});
    await settle();
    expect(fetched, 0);

    final Effect shown = effect(() => roasts());
    await settle();
    expect(described(roasts), {
      'kind': 'resource',
      'status': 'ready',
      'data': ['Kestrel'],
    });
    shown.dispose();
    roasts.dispose();
  });

  test('a failed resource carries its error', () async {
    final roasts = resource<int>(() async => throw const Offline());
    final Effect shown = effect(() => roasts());
    await settle();
    final Map<String, Object?> now = described(roasts);
    expect(now['status'], 'failed');
    expect(now['error'], isNotEmpty);
    shown.dispose();
    roasts.dispose();
  });

  test('describing does not subscribe whoever asks', () {
    final count = state(1);
    var runs = 0;
    final Effect asking = effect(() {
      runs++;
      quillDescribe(count);
    });
    count.set(2);
    expect(runs, 1);
    asking.dispose();
  });

  test('a secret is never written out, only whether there is one', () async {
    await openSecretStore(MemoryStore());
    final token = secret('token');
    expect(described(token), {'kind': 'secret', 'key': 'token', 'set': false});
    token.set('ghp_do_not_print_me');
    expect(described(token), {'kind': 'secret', 'key': 'token', 'set': true});
    expect(quillDescribe(token), isNot(contains('ghp_do_not_print_me')));
    expect(quillDescribeAll([token, state(1)]), isNot(contains('ghp_do_not_print_me')));
    token.clear();
  });

  test('a value of the app\'s own type is written through its shape', () {
    final roastShape = shape<Roast>(Roast.new, {'name': (Roast r) => r.name, 'kilos': (Roast r) => r.kilos});
    expect(roastShape, isNotNull);
    expect(described(state(const Roast('Kestrel', 22))), {
      'kind': 'state',
      'value': {'name': 'Kestrel', 'kilos': 22},
    });
    expect(described(state([const Roast('Kestrel', 22)]))['value'], [
      {'name': 'Kestrel', 'kilos': 22},
    ]);
  });

  test('anything else is null, so the tool can leave it out', () {
    expect(quillDescribe('text'), 'null');
    expect(quillDescribe(null), 'null');
    expect(quillDescribe(const Roast('Kestrel', 22)), 'null');
  });

  test('long lists and texts are cut', () {
    final List<Object?> many = quillValue(List<int>.generate(50, (int i) => i))! as List<Object?>;
    expect(many.length, 21);
    expect(many.last, '… 30 more');
    expect((quillValue('x' * 1000)! as String).length, 401);
    final Map<String, Object?> wide = quillValue({for (var i = 0; i < 30; i++) 'k$i': i})! as Map<String, Object?>;
    expect(wide['…'], '10 more');
  });

  test('server calls are noted with their status or error, the oldest giving way', () async {
    final server = api('https://example.test');
    final answers = stub({'GET /roasts': (call) => const Reply(200, <Object?>[])});
    server.use(answers.answer);
    await server.get<Object?>('/roasts');
    await expectLater(server.get<Object?>('/missing'), throwsA(anything));

    var calls = (jsonDecode(quillCalls())! as List<Object?>).cast<Map<String, Object?>>();
    expect(calls.length, 2);
    expect(calls[0]['method'], 'GET');
    expect(calls[0]['url'], 'https://example.test/roasts');
    expect(calls[0]['status'], 200);
    expect(calls[0]['waiting'], false);
    expect(calls[1]['status'], 404);
    expect(calls[1]['error'], isNotNull);

    // A refusal is an answer: its status is kept beside the error.
    answers.fail('GET /roasts', const Reply(503));
    await expectLater(server.get<Object?>('/roasts'), throwsA(anything));
    calls = (jsonDecode(quillCalls())! as List<Object?>).cast<Map<String, Object?>>();
    expect(calls.last['status'], 503);
    expect(calls.last['error'], isNotNull);
    answers.reset();

    for (var i = 0; i < 60; i++) {
      await server.get<Object?>('/roasts');
    }
    calls = (jsonDecode(quillCalls())! as List<Object?>).cast<Map<String, Object?>>();
    expect(calls.length, 50);
  });
}
