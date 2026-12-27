import 'dart:async';

import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

class const User(final String login, final String? name);

final userShape = shape<User>(User.new, {'login': (u) => u.login, 'name': (u) => u.name});

Future<void> settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  var token = 'good';
  var signedOut = 0;
  final sent = <Object?>[];
  final people = <Map<String, Object?>>[
    for (var i = 1; i <= 5; i++) {'login': 'user$i', 'name': 'User $i'},
  ];

  final server = stub({
    'GET /user': (call) => call.request.headers['authorization'] == 'Bearer good'
        ? {'login': 'ana', 'name': 'Ana Torres'}
        : const Reply(401, {'message': 'Bad credentials'}),
    'GET /users/:login': (call) => call.path['login'] == 'nobody'
        ? const Reply(404, {'message': 'Not Found'})
        : {'login': call.path['login'], 'name': null},
    // Pages named by a Link header, as GitHub does.
    'GET /people': (call) {
      final int page = int.parse(call.query('page') ?? '1');
      final int from = (page - 1) * 2;
      final bool more = from + 2 < people.length;
      return Reply(200, people.skip(from).take(2).toList(), {
        if (more) 'link': '<https://api.test/people?page=${page + 1}&q=${call.query('q') ?? ''}>; rel="next"',
      });
    },
    // Pages named in the body, with the list wrapped.
    'GET /feed': (call) {
      final int after = int.parse(call.query('after') ?? '0');
      return {'data': people.skip(after).take(2).toList(), 'next': after + 2 < people.length ? after + 2 : null};
    },
    'POST /users/:login/notes': (call) {
      sent.add(call.body);
      final String text = (call.body! as Map)['text'] as String;
      return text.isEmpty ? const Reply(422, {'message': 'Text is required'}) : Reply(201, {'id': 7, 'text': text});
    },
    'GET /broken': (call) => const Reply(500, 'upstream exploded'),
    'DELETE /users/:login': (call) => const Reply(204),
  });

  final service = api(
    'https://api.test/',
    headers: () => {'Authorization': 'Bearer $token'},
    onUnauthorized: () => signedOut++,
  );

  setUp(() async {
    await openStore(MemoryStore());
    outbox.retryDelay = null;
    outbox.reset();
    server.reset();
    service.use(server.answer);
    token = 'good';
    signedOut = 0;
    sent.clear();
  });

  group('api', () {
    test('reads the answer into a type through its shape', () async {
      final User me = await service.get('/user', shape: userShape);
      expect(me.login, 'ana');
      expect(me.name, 'Ana Torres');
      // A path with a parameter, and plain JSON without a shape.
      final Map<String, Object?> raw = await service.get('/users/leo');
      expect(raw['login'], 'leo');
      expect(server.calls, ['GET /user', 'GET /users/leo']);
    });

    test('a 401 says so and runs the sign-out hook', () async {
      token = 'expired';
      await expectLater(service.get<Object?>('/user'), throwsA(isA<Unauthorized>()));
      expect(signedOut, 1);
    });

    test('other failures are told apart', () async {
      await expectLater(
        service.get<Object?>('/users/nobody'),
        throwsA(isA<ServerError>().having((e) => e.status, 'status', 404).having((e) => '$e', 'message', 'Not Found')),
      );
      await expectLater(
        service.get<Object?>('/broken'),
        throwsA(isA<ServerError>().having((e) => '$e', 'message', 'upstream exploded')),
      );
      await expectLater(service.get<Object?>('/no/such/route'), throwsA(isA<ServerError>()));
      server.reachable = false;
      await expectLater(service.get<Object?>('/user'), throwsA(isA<Offline>()));
    });

    test('a write sends its body as given and reads the answer', () async {
      final Map<String, Object?> made = await service.post('/users/ana/notes', body: {'text': 'hello'});
      expect(made, {'id': 7, 'text': 'hello'});
      expect(sent, [
        {'text': 'hello'},
      ]);
      await service.delete<Object?>('/users/ana');
      expect(server.calls.last, 'DELETE /users/ana');
    });

    test('a write the server refuses for good is Rejected', () async {
      await expectLater(
        service.post<Object?>('/users/ana/notes', body: {'text': ''}),
        throwsA(isA<Rejected>().having((e) => e.reason, 'reason', 'Text is required')),
      );
    });

    test('query values are added, and nulls left out', () async {
      await service.get<Object?>('/people', query: {'q': 'x', 'page': 2, 'unused': null});
      expect(server.calls.single, 'GET /people');
      final list = paged<User, String>(
        (cursor) => service.page('/people', cursor, shape: userShape, query: {'q': 'x'}),
      );
      final watching = effect(() => list());
      await settle();
      expect(list.data!.map((u) => u.login), ['user1', 'user2']);
      watching.dispose();
    });
  });

  group('paging', () {
    test('follows the server\'s Link header until there is no next page', () async {
      final list = paged<User, String>((cursor) => service.page('/people', cursor, shape: userShape));
      final watching = effect(() => list());
      await settle();
      expect(list.hasMore, true);
      await list.loadMore();
      await list.loadMore();
      expect(list.data!.map((u) => u.login), ['user1', 'user2', 'user3', 'user4', 'user5']);
      expect(list.hasMore, false);
      watching.dispose();
    });

    test('reads the next page from the body when the server says it there', () async {
      final list = paged<User, int>(
        (cursor) => service.page(
          '/feed',
          cursor,
          shape: userShape,
          items: (body) => (body! as Map)['data'],
          next: (reply) => (reply.body! as Map)['next'],
          cursorParameter: 'after',
        ),
      );
      final watching = effect(() => list());
      await settle();
      await list.loadMore();
      await list.loadMore();
      expect(list.data!.length, 5);
      expect(list.hasMore, false);
      watching.dispose();
    });
  });

  group('with the rest of the framework', () {
    test('a resource over the api goes Failed when offline and Ready when back', () async {
      final me = resource(() => service.get('/user', shape: userShape));
      server.reachable = false;
      final watching = effect(() => me());
      await settle();
      expect(me.error, isA<Offline>());
      server.reachable = true;
      await me.reload();
      await settle();
      expect(me.data!.login, 'ana');
      watching.dispose();
    });

    test('a queued write waits while offline, and a refused one is set aside', () async {
      final note = queued<String>(
        'api.note',
        (text) => service.post<Object?>('/users/ana/notes', body: {'text': text}),
      );
      server.reachable = false;
      note('later');
      await settle();
      expect(outbox.waiting, 1);
      server.reachable = true;
      await outbox.flush();
      expect(outbox.waiting, 0);
      expect(sent.last, {'text': 'later'});

      note('');
      await settle();
      expect(outbox.waiting, 0);
      expect(outbox.failed.single.error, 'Text is required');
    });

    test('one route of a stand-in can fail while the others answer', () async {
      final other = stub({
        'GET /user': (call) => {'login': 'sample', 'name': null},
        'GET /users/:login': (call) => {'login': call.path['login'], 'name': null},
      });
      final Override sample = service.answeredBy(other.answer);
      sample.apply();
      other.fail('GET /users/:login', const Reply(500, {'message': 'Broken'}));
      expect((await service.get('/user', shape: userShape)).login, 'sample');
      await expectLater(
        service.get('/users/ana', shape: userShape),
        throwsA(isA<ServerError>().having((ServerError e) => e.status, 'status', 500)),
      );
      other.reset();
      other.fail('GET /user');
      await expectLater(service.get('/user', shape: userShape), throwsA(isA<Offline>()));
      expect((await service.get('/users/ana', shape: userShape)).login, 'ana');
      other.reset();
      expect((await service.get('/user', shape: userShape)).login, 'sample');
      sample.restore();
    });

    test('a stand-in can turn down requests without the right credentials', () async {
      final other = stub({
        'GET /user': (call) => {'login': 'sample', 'name': null},
      }, accepts: (Request request) => request.headers['authorization'] == 'Bearer right');
      final Override sample = service.answeredBy(other.answer);
      sample.apply();
      await expectLater(
        service.get('/user', shape: userShape, headers: {'Authorization': 'Bearer wrong'}),
        throwsA(isA<Unauthorized>()),
      );
      expect(
        (await service.get('/user', shape: userShape, headers: {'Authorization': 'Bearer right'})).login,
        'sample',
      );
      expect(other.calls, ['GET /user', 'GET /user']);
      sample.restore();
    });

    test('a stand-in is given the file of an upload, and the progress reaches the end', () async {
      Upload? got;
      final other = stub({
        'POST /photos': (call) {
          got = call.request.upload;
          return {'login': 'cat', 'name': null};
        },
      });
      final Override sample = service.answeredBy(other.answer);
      sample.apply();
      final progress = <double>[];
      final User made = await service.upload(
        '/photos',
        const Upload([1, 2, 3], filename: 'cat.jpg', fields: {'album': 'pets'}),
        shape: userShape,
        onProgress: progress.add,
      );
      expect(made.login, 'cat');
      expect(got!.filename, 'cat.jpg');
      expect(got!.bytes, [1, 2, 3]);
      expect(got!.fields, {'album': 'pets'});
      expect(progress, [1]);
      sample.restore();
    });

    test('a request to a stand-in can be cancelled too', () async {
      final answerLater = Completer<void>();
      Future<Reply> slow(Request request) async {
        await answerLater.future;
        return const Reply(200, {'login': 'late', 'name': null});
      }

      final Override sample = service.answeredBy(slow);
      sample.apply();
      final cancel = Cancel();
      Object? failure;
      final Future<void> waiting = service
          .get('/user', shape: userShape, cancel: cancel)
          .then<void>((_) {}, onError: (Object error) => failure = error);
      await settle();
      cancel();
      await waiting;
      expect(failure, isA<Cancelled>());
      answerLater.complete();
      await settle();
      sample.restore();
    });

    test('an example can put a stand-in in place of the network', () async {
      final other = stub({
        'GET /user': (call) => {'login': 'sample', 'name': null},
      });
      final Override sample = service.answeredBy(other.answer);
      sample.apply();
      expect((await service.get('/user', shape: userShape)).login, 'sample');
      sample.restore();
      expect((await service.get('/user', shape: userShape)).login, 'ana');
    });
  });
}
