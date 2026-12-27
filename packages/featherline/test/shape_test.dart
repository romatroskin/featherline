import 'dart:convert';

import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

enum Priority { low, high }

class const User(final String name, final int age);

class const Repo(final String name, final String owner, final int stars, final bool isFork, [final String? license]);

class const Task(
  final int id,
  final String title,
  final bool done, [
  final String notes = '',
  final double weight = 1,
  final DateTime? due,
  final List<String> tags = const <String>[],
  final User? owner,
  final Priority priority = Priority.low,
]);

final userShape = shape<User>(User.new, {'name': (u) => u.name, 'age': (u) => u.age});

final taskShape = shape<Task>(
  Task.new,
  {
    'id': (t) => t.id,
    'title': (t) => t.title,
    'done': (t) => t.done,
    'notes': (t) => t.notes,
    'weight': (t) => t.weight,
    'due': (t) => t.due,
    'tags': (t) => t.tags,
    'owner': (t) => t.owner,
    'priority': (t) => t.priority,
  },
  using: {
    'weight': decimal,
    'due': date,
    'tags': listOf<String>(),
    'owner': userShape,
    'priority': oneOf(Priority.values),
  },
);

void main() {
  final due = DateTime.utc(2027, 1, 2, 9, 30).toLocal();
  final full = Task(7, 'Pack', true, 'Light', 3, due, const ['trip', 'home'], const User('Ana', 30), Priority.high);

  group('shape', () {
    test('writes every field and reads the same value back', () {
      final Object? json = jsonDecode(jsonEncode(taskShape.toJson(full)));
      expect(json, {
        'id': 7,
        'title': 'Pack',
        'done': true,
        'notes': 'Light',
        'weight': 3,
        'due': '2027-01-02T09:30:00.000Z',
        'tags': ['trip', 'home'],
        'owner': {'name': 'Ana', 'age': 30},
        'priority': 'high',
      });
      final Task back = taskShape.fromJson(json);
      expect(back.id, 7);
      expect(back.weight, 3.0);
      expect(back.due, due);
      expect(back.tags, ['trip', 'home']);
      expect(back.owner!.name, 'Ana');
      expect(back.priority, Priority.high);
      expect(taskShape.problemWith(full), null);
    });

    test('fields missing at the end keep the constructor defaults', () {
      final Task old = taskShape.fromJson({'id': 1, 'title': 'Old', 'done': false});
      expect(old.notes, '');
      expect(old.weight, 1);
      expect(old.tags, isEmpty);
      expect(old.priority, Priority.low);
      expect(old.owner, null);
    });

    test('null fields stay null in both directions', () {
      const bare = Task(2, 'Bare', false);
      final Object? json = jsonDecode(jsonEncode(taskShape.toJson(bare)));
      expect((json! as Map)['due'], null);
      expect(taskShape.fromJson(json).due, null);
      expect(taskShape.problemWith(bare), null);
    });

    test('lists, nullable values and maps of a shape', () {
      final Shape<List<User>> users = userShape.list;
      final Object? json = jsonDecode(jsonEncode(users.toJson(const [User('Ana', 30), User('Leo', 4)])));
      expect(users.fromJson(json).map((u) => u.name), ['Ana', 'Leo']);
      expect(userShape.orNull.fromJson(null), null);
      expect(userShape.orNull.toJson(null), null);
      final Shape<Map<String, User>> byId = mapOf(userShape);
      expect(byId.fromJson(jsonDecode(jsonEncode(byId.toJson({'a': const User('Ana', 30)}))))['a']!.age, 30);
      expect(mapOf<int>().fromJson({'x': 1}), {'x': 1});
    });

    test('a dotted name reaches into nested JSON, and a field can count by being there', () {
      final repo = shape<Repo>(
        Repo.new,
        {
          'name': (r) => r.name,
          'owner.login': (r) => r.owner,
          'stargazers_count': (r) => r.stars,
          'parent': (r) => r.isFork,
          'license.spdx.id': (r) => r.license,
        },
        using: {'parent': present},
      );
      final Repo read = repo.fromJson({
        'name': 'featherline',
        'owner': {'login': 'puffpuff', 'id': 7},
        'stargazers_count': 12,
        'parent': {'name': 'upstream'},
        'license': {
          'spdx': {'id': 'BSD-3-Clause'},
        },
      });
      expect(read.owner, 'puffpuff');
      expect(read.stars, 12);
      expect(read.isFork, true);
      expect(read.license, 'BSD-3-Clause');
      expect(repo.toJson(read), {
        'name': 'featherline',
        'owner': {'login': 'puffpuff'},
        'stargazers_count': 12,
        'parent': <String, Object?>{},
        'license': {
          'spdx': {'id': 'BSD-3-Clause'},
        },
      });
      // Missing branches read as null, and an absent marker as false.
      final Repo bare = repo.fromJson({
        'name': 'x',
        'owner': {'login': 'y'},
        'stargazers_count': 0,
      });
      expect(bare.isFork, false);
      expect(bare.license, null);
      expect(repo.problemWith(read), null);
      expect(repo.problemWith(bare), null);
    });

    test('JSON that does not fit says which field and why', () {
      expect(() => taskShape.fromJson('text'), throwsFormatException);
      expect(() => taskShape.fromJson({'id': 'one', 'title': 'T', 'done': false}), throwsFormatException);
      String message(Object? json) {
        try {
          taskShape.fromJson(json);
        } on FormatException catch (e) {
          return e.message;
        }
        return 'no error';
      }

      expect(
        message({'id': 1, 'title': 'T', 'done': false, 'notes': '', 'weight': 1, 'due': 'soon'}),
        contains('Task.due'),
      );
      expect(
        message({
          'id': 1,
          'title': 'T',
          'done': false,
          'notes': '',
          'weight': 1,
          'due': null,
          'tags': [1],
        }),
        contains('Task.tags'),
      );
      expect(
        message({
          'id': 1,
          'title': 'T',
          'done': false,
          'notes': '',
          'weight': 1,
          'due': null,
          'tags': <Object?>[],
          'owner': null,
          'priority': 'urgent',
        }),
        contains('low, high'),
      );
      expect(message({'id': 'one', 'title': 'T', 'done': false}), contains('in that order'));
    });

    test('a shape whose fields do not match the constructor is caught by a sample', () {
      // The fields are in the wrong order.
      final wrong = shape<User>(User.new, {'age': (u) => u.age, 'name': (u) => u.name});
      expect(wrong.problemWith(const User('Ana', 30)), contains('in that order'));
      // A required argument is missing.
      final short = shape<Task>(Task.new, {'id': (t) => t.id, 'title': (t) => t.title});
      expect(short.problemWith(const Task(1, 'T', true)), contains('in that order'));
      // A field of the wrong type.
      final mistyped = shape<User>(User.new, {'name': (u) => u.name, 'age': (u) => '${u.age}'});
      expect(mistyped.problemWith(const User('Ana', 30)), contains('in that order'));
      expect(() => shape<User>(User.new, {'name': (u) => u.name}, using: {'age': decimal}), throwsArgumentError);
    });
  });

  group('shape in saved state, resources and queued writes', () {
    test('stored keeps a list of values through a restart', () async {
      final store = MemoryStore();
      await openStore(store);
      final people = stored('s.people', const <User>[], shape: userShape.list);
      people.set(const [User('Ana', 30)]);
      expect(store.read('s.people'), '[{"name":"Ana","age":30}]');
      await openStore(MemoryStore());
      expect(people(), isEmpty);
      await openStore(MemoryStore(store.contents));
      expect(people().single.name, 'Ana');
    });

    test('a cached resource and a queued write use it too', () async {
      final store = MemoryStore();
      await openStore(store);
      final team = resource(() async => const [User('Leo', 4)], cache: 's.team', shape: userShape.list);
      team();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(store.read('cache.s.team'), '{"v":[{"name":"Leo","age":4}]}');
      team.dispose();

      outbox.retryDelay = null;
      final sent = <String>[];
      var reachable = false;
      final invite = queued('s.invite', (User u) async {
        if (!reachable) {
          throw StateError('offline');
        }
        sent.add(u.name);
      }, shape: userShape);
      invite(const User('Ana', 30));
      await Future<void>.delayed(Duration.zero);
      expect(store.read('_outbox'), contains('{"name":"Ana","age":30}'));
      expect(invite.pending.single.age, 30);
      reachable = true;
      await outbox.flush();
      expect(sent, ['Ana']);
      outbox.reset();
    });
  });
}
