import 'package:featherline/core.dart';
import 'package:featherline_background/featherline_background.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notes what it is asked, in order, in place of a device.
class Noted implements BackgroundCarrier {
  final List<String> asked = <String>[];

  @override
  Future<void> start(Function? entry) async => asked.add(entry == null ? 'start' : 'start with tasks');

  @override
  Future<void> every(String task, Duration every, {required bool online}) async =>
      asked.add('every $task ${every.inMinutes}m online=$online');

  @override
  Future<void> soon(String task, {required bool online, Duration? after}) async =>
      asked.add('soon $task online=$online after=${after?.inSeconds}');

  @override
  Future<void> stop(String task) async => asked.add('stop $task');

  @override
  Future<void> stopAll() async => asked.add('stop all');

  @override
  Future<void> hold() async => asked.add('hold');

  @override
  Future<void> release() async => asked.add('release');
}

void inBackground() {}

void main() {
  test('tasks are handed to the carrier as they are asked for', () async {
    final Noted device = Noted();
    await useBackground(tasks: inBackground, carrier: device);
    await background.every('dev.example.sync', const Duration(hours: 4));
    await background.soon('dev.example.send', online: false, after: const Duration(seconds: 30));
    await background.stop('dev.example.sync');
    await background.stopAll();
    expect(device.asked, <String>[
      'start with tasks',
      'every dev.example.sync 240m online=true',
      'soon dev.example.send online=false after=30',
      'stop dev.example.sync',
      'stop all',
    ]);
  });

  test('with no function to run them, a task cannot be scheduled, and says why', () async {
    await useBackground(carrier: Noted());
    expect(
      () => background.soon('dev.example.send'),
      throwsA(isA<StateError>().having((StateError e) => e.message, 'message', contains('runBackground'))),
    );
  });

  test('time is asked for while a call is under way, and given back after the last', () async {
    final Noted device = Noted();
    await useBackground(carrier: device);
    final Api server = api('https://example.test')
      ..use((Request request) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return const Reply(200, <String, Object?>{'ok': true});
      });
    final Future<Object?> one = server.get<Object?>('/slow');
    final Future<Object?> two = server.get<Object?>('/slow');
    expect(device.asked, <String>['start', 'hold']);
    await Future.wait(<Future<Object?>>[one, two]);
    await Future<void>.delayed(Duration.zero);
    // Held once for the two of them, and released once both are over.
    expect(device.asked, <String>['start', 'hold', 'release']);
  });

  test('without it, no time is asked for', () async {
    final Noted device = Noted();
    await useBackground(carrier: device, finishCalls: false);
    final Api server = api('https://example.test')
      ..use((Request request) async => const Reply(200, <String, Object?>{}));
    await server.get<Object?>('/quick');
    expect(device.asked, <String>['start']);
  });

  test('a task that is due is run, one that fails says so, and one not known is taken as done', () async {
    int ran = 0;
    final Map<String, BackgroundTask> tasks = <String, BackgroundTask>{
      'dev.example.sync': () async => ran++,
      'dev.example.broken': () async => throw StateError('no connection'),
    };
    expect(await runTask(tasks, 'dev.example.sync', open: false), isTrue);
    expect(ran, 1);
    expect(await runTask(tasks, 'dev.example.broken', open: false), isFalse);
    expect(await runTask(tasks, 'dev.example.gone', open: false), isTrue);
  });
}
