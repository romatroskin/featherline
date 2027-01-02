/// Work that goes on when the app is not in front, for Featherline.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await useBackground(tasks: inBackground);
///   runApp(App(home: home));
/// }
///
/// // What the system runs when a task is due. It is started on its own,
/// // without `main`, so it names the tasks itself.
/// @pragma('vm:entry-point')
/// void inBackground() => runBackground({
///   'dev.example.roasts.sync': () => outbox.flush(),
/// });
/// ```
///
/// Then, anywhere:
///
/// ```dart
/// await background.every('dev.example.roasts.sync', const Duration(hours: 4));
/// await background.soon('dev.example.roasts.sync');
/// ```
///
/// With `useBackground` alone, and no tasks at all, a call to a server that
/// is under way when the app is left is given a little more time to finish.
library;

import 'dart:async';

import 'package:featherline/featherline.dart' show DeviceStore, SecretStore;
import 'package:featherline/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

/// Something the app does in the background. It is done when the future
/// completes; a future that fails is tried again later where the system
/// allows it (Android).
typedef BackgroundTask = Future<void> Function();

/// What hands tasks to the system and asks it for time. [DeviceBackground]
/// is the one for a device; a test gives its own.
abstract class BackgroundCarrier {
  /// Makes ready, with the function the system starts when a task is due.
  Future<void> start(Function? entry);

  /// Has [task] run again and again, about [every] that often.
  Future<void> every(String task, Duration every, {required bool online});

  /// Has [task] run once, as soon as the system allows, or [after] that
  /// long.
  Future<void> soon(String task, {required bool online, Duration? after});

  /// Has [task] run no more.
  Future<void> stop(String task);

  /// Has no task run any more.
  Future<void> stopAll();

  /// Asks the system to let the app go on for a while after it is left.
  Future<void> hold();

  /// Says the app needs no more time.
  Future<void> release();
}

/// Hands tasks to the system's own scheduler (WorkManager on Android,
/// BGTaskScheduler on iOS), and asks iOS for time to finish what is under
/// way when the app is left.
///
/// On any other platform nothing is scheduled and no time is asked for.
class DeviceBackground implements BackgroundCarrier {
  /// The carrier for a device.
  DeviceBackground();

  static const MethodChannel _channel = MethodChannel('featherline_background');

  bool get _schedules =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  bool get _apple => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Constraints _when(bool online) => Constraints(networkType: online ? NetworkType.connected : NetworkType.notRequired);

  @override
  Future<void> start(Function? entry) async {
    if (entry != null && _schedules) {
      await Workmanager().initialize(entry);
    }
  }

  @override
  Future<void> every(String task, Duration every, {required bool online}) async {
    if (!_schedules) {
      return;
    }
    await Workmanager().registerPeriodicTask(
      task,
      task,
      frequency: every,
      constraints: _when(online),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  }

  @override
  Future<void> soon(String task, {required bool online, Duration? after}) async {
    if (!_schedules) {
      return;
    }
    if (_apple) {
      // On iOS work for later is a processing task: the system picks the
      // moment, usually while the device is idle.
      await Workmanager().registerProcessingTask(task, task, initialDelay: after, constraints: _when(online));
      return;
    }
    await Workmanager().registerOneOffTask(
      task,
      task,
      initialDelay: after,
      constraints: _when(online),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  @override
  Future<void> stop(String task) async {
    if (_schedules) {
      await Workmanager().cancelByUniqueName(task);
    }
  }

  @override
  Future<void> stopAll() async {
    if (_schedules) {
      await Workmanager().cancelAll();
    }
  }

  @override
  Future<void> hold() async {
    if (_apple) {
      await _channel.invokeMethod<void>('hold');
    }
  }

  @override
  Future<void> release() async {
    if (_apple) {
      await _channel.invokeMethod<void>('release');
    }
  }
}

/// Work in the background: see [background].
class Background {
  Background._();

  BackgroundCarrier? _carrier;
  bool _entry = false;
  void Function()? _unwatch;
  bool _held = false;

  BackgroundCarrier _ready({bool tasks = true}) {
    final BackgroundCarrier? carrier = _carrier;
    if (carrier == null) {
      throw StateError('Call useBackground in main before scheduling work in the background.');
    }
    if (tasks && !_entry) {
      throw StateError(
        'useBackground was given no function to run tasks with. Pass one: useBackground(tasks: inBackground), '
        'where inBackground calls runBackground with the tasks.',
      );
    }
    return carrier;
  }

  /// Has [task] run again and again, about [every] that often, whether the
  /// app is open or not. With [online] (the default) only while there is a
  /// connection.
  ///
  /// The system decides the moment: Android runs it no more often than
  /// every fifteen minutes, and iOS when it judges the app is used, which
  /// can be once a day. Calling this again for the same [task] changes how
  /// often; it does not add a second one.
  ///
  /// On iOS [task] is an identifier the app lists in its `Info.plist`: see
  /// the package's README.
  Future<void> every(String task, Duration every, {bool online = true}) => _ready().every(task, every, online: online);

  /// Has [task] run once, as soon as the system allows: when there is a
  /// connection, with [online], and not before [after] has passed.
  ///
  /// This is for work that must not be lost when the app is closed: it is
  /// done later, by the system, even if the app is not opened again.
  Future<void> soon(String task, {bool online = true, Duration? after}) =>
      _ready().soon(task, online: online, after: after);

  /// Has [task] run no more.
  Future<void> stop(String task) => _ready().stop(task);

  /// Has no task run any more.
  Future<void> stopAll() => _ready().stopAll();

  void _calls(int underWay) {
    final BackgroundCarrier? carrier = _carrier;
    if (carrier == null) {
      return;
    }
    // Time is asked for while a call is under way, and given back when
    // the last one is over.
    if (underWay > 0 && !_held) {
      _held = true;
      unawaited(carrier.hold().catchError((Object _) {}));
    } else if (underWay == 0 && _held) {
      _held = false;
      unawaited(carrier.release().catchError((Object _) {}));
    }
  }
}

/// Work that goes on when the app is not in front: tasks the system runs
/// later, again and again or once. Call [useBackground] first.
final Background background = Background._();

/// Makes work in the background ready. Call it once in `main`, before
/// `runApp`.
///
/// [tasks] is what the system starts when a task is due: a function at the
/// top of a file, marked `@pragma('vm:entry-point')`, that calls
/// [runBackground] with the app's tasks. Without it no task can be
/// scheduled, and the rest still holds.
///
/// With [finishCalls] (the default), a call to a server that is under way
/// when the app is left is given more time to finish: about half a minute
/// on iOS, which otherwise stops the app within seconds. Android lets a
/// call that is under way go on by itself.
///
/// [carrier] is for tests.
Future<void> useBackground({Function? tasks, bool finishCalls = true, BackgroundCarrier? carrier}) async {
  final Function? entry = tasks;
  final BackgroundCarrier using = carrier ?? DeviceBackground();
  background._unwatch?.call();
  background
    .._carrier = using
    .._entry = entry != null
    .._held = false
    .._unwatch = finishCalls ? onCallsUnderWay(background._calls) : null;
  await using.start(entry);
}

/// Runs the app's [tasks] when the system says one is due. Call it from the
/// function given to [useBackground] as `tasks`, and from nowhere else.
///
/// That function is started on its own, without `main` having run: what a
/// task needs, it makes ready itself. Saved state and secrets (`stored`,
/// `secret`) are opened here first, so a task can read a token and send
/// what is waiting; and what it saves is on the disk before it is done.
///
/// A task that throws is tried again later on Android. A task this does
/// not know is taken as done.
void runBackground(Map<String, BackgroundTask> tasks) {
  Workmanager().executeTask((String task, Map<String, dynamic>? input) => runTask(tasks, task));
}

/// Runs the one of [tasks] called [task], with the app's saved state open.
/// True when it is done, false when it failed and may be tried again.
///
/// [runBackground] calls this; it is here on its own so that it can be
/// tested without a device.
@visibleForTesting
Future<bool> runTask(Map<String, BackgroundTask> tasks, String task, {bool open = true}) async {
  final BackgroundTask? run = tasks[task];
  if (run == null) {
    return true;
  }
  try {
    // In the app itself these are open already; started on its own, not.
    if (open && activeStore is MemoryStore) {
      WidgetsFlutterBinding.ensureInitialized();
      await openStore(DeviceStore());
      await openSecretStore(SecretStore());
    }
    await run();
    // What the task saved has to reach the disk before the system is told
    // it is done, and may end the work there and then.
    await whenSaved();
    return true;
  } on Object {
    return false;
  }
}
