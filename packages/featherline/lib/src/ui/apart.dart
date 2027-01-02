import 'dart:async';
import 'dart:ui' show CallbackHandle, PluginUtilities;

import 'package:flutter/widgets.dart';

import '../core/storage.dart';
import 'device_store.dart';

const String _kept = 'featherline.entry.';

/// Runs [work] in code the system started on its own, without `main`: a
/// push that arrives while the app is closed, a task in the background.
///
/// Such code starts with nothing made ready. Saved state and secrets
/// (`stored`, `secret`) are opened here first, so [work] can read a token
/// and send what is waiting; and what it saves is on the disk before this
/// is done, because the system may end the work there and then.
///
/// The packages that start code this way call it for you: an app seldom
/// does.
Future<void> apart(FutureOr<void> Function() work) async {
  // In the app itself these are open already; started on its own, not.
  if (activeStore is MemoryStore) {
    WidgetsFlutterBinding.ensureInitialized();
    await openStore(DeviceStore());
    await openSecretStore(SecretStore());
  }
  await work();
  await whenSaved();
}

/// Remembers [entry] under [name], so code the system starts on its own can
/// find it again with [keptEntry]: the app is not running then, and nothing
/// it held in memory is there.
///
/// [entry] has to be a function at the top of a file (or a static one),
/// marked `@pragma('vm:entry-point')`: only those can be found again.
Future<void> keepEntry(String name, Function entry) async {
  final CallbackHandle? handle = PluginUtilities.getCallbackHandle(entry);
  if (handle == null) {
    throw ArgumentError.value(
      entry,
      'entry',
      "has to be a function at the top of a file, marked @pragma('vm:entry-point'), to be run while the app is closed",
    );
  }
  WidgetsFlutterBinding.ensureInitialized();
  final DeviceStore store = DeviceStore(prefix: _kept);
  await store.load();
  await store.write(name, '${handle.toRawHandle()}');
}

/// The function [keepEntry] remembered under [name], or null when there is
/// none.
Future<Function?> keptEntry(String name) async {
  WidgetsFlutterBinding.ensureInitialized();
  final DeviceStore store = DeviceStore(prefix: _kept);
  await store.load();
  final int? raw = int.tryParse(store.read(name) ?? '');
  if (raw == null) {
    return null;
  }
  return PluginUtilities.getCallbackFromHandle(CallbackHandle.fromRawHandle(raw));
}
