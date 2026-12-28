/// Push notifications: messages a server sends to the device, which arrive
/// whether or not the app is open.
///
/// Featherline does not deliver pushes itself. A *carrier* does: Firebase,
/// OneSignal, Apple's own service, or one of your own. Each comes as its own
/// package and plugs in here, so the app's code is the same whichever is
/// behind it, and a stand-in makes examples and tests work with none.
///
/// ```dart
/// Future<void> main() async {
///   await usePush(FirebaseCarrier());   // from featherline_push_firebase
///   runApp(App(home: home));
/// }
/// ```
library;

import 'dart:async';

import 'notification.dart';
import 'permission.dart';
import 'reactive.dart';

/// A push as it reached the device.
// ignore: public_member_api_docs, the class comment is the constructor's too
class const PushMessage({
  /// The line shown first.
  final String? title,

  /// The text under the title.
  final String? body,

  /// The path of the screen a tap on it opens, as in `notify(open:)`. A
  /// server sets it by sending `open` in the push's data.
  final String? open,

  /// Everything else the server sent along, as it arrived.
  final Map<String, Object?> data = const <String, Object?>{},
}) {
  /// A message made from the data a push carries: `open` is taken from the
  /// data, where every carrier's server side can put it.
  factory PushMessage.fromData(Map<String, Object?> data, {String? title, String? body}) => PushMessage(
    title: title,
    body: body,
    open: switch (data['open']) {
      final String path when path.isNotEmpty => path,
      _ => null,
    },
    data: data,
  );

  @override
  String toString() => 'PushMessage(${title ?? body ?? data})';
}

/// What a carrier reports back while it runs.
// ignore: public_member_api_docs, the class comment is the constructor's too
class const PushEvents({
  /// The device's address changed: a new one, or null when it has none.
  required final void Function(String? token) token,

  /// A push arrived while the app was open.
  required final void Function(PushMessage message) arrived,

  /// The user tapped a push, which may be what started the app.
  required final void Function(PushMessage message) opened,
});

/// A service that delivers pushes to this device. Implement it to connect a
/// service Featherline has no package for.
abstract interface class PushCarrier {
  /// Connects to the service and starts reporting to [events]. Called once,
  /// by [usePush]. It does not ask the user for anything.
  Future<void> start(PushEvents events);

  /// Registers this device with the service and answers its address there:
  /// the token a server sends pushes to. Called once the user has allowed
  /// notifications. Null when the service has none to give.
  Future<String?> register();

  /// Stops pushes to this device and forgets its address.
  Future<void> unregister();

  /// Subscribes the device to [topic], for services that deliver by topic.
  Future<void> follow(String topic);

  /// Ends a subscription to [topic].
  Future<void> unfollow(String topic);
}

/// A carrier that delivers nothing by itself. It is what examples, the
/// check and tests run on, and what an app has until [usePush] is called.
///
/// A test plays the server and the user: [deliver] makes a push arrive,
/// [tap] is the user tapping one.
class MemoryPush implements PushCarrier {
  /// A stand-in whose device has the address [address].
  MemoryPush({this.address = 'sample-device-token'});

  /// The address [register] gives.
  final String? address;

  /// The topics now followed.
  final Set<String> topics = <String>{};

  /// Whether the device is registered.
  bool registered = false;

  PushEvents? _events;

  @override
  Future<void> start(PushEvents events) async => _events = events;

  @override
  Future<String?> register() async {
    registered = true;
    return address;
  }

  @override
  Future<void> unregister() async {
    registered = false;
    topics.clear();
  }

  @override
  Future<void> follow(String topic) async => topics.add(topic);

  @override
  Future<void> unfollow(String topic) async => topics.remove(topic);

  /// A push arrives while the app is open.
  void deliver(PushMessage message) => _events?.arrived(message);

  /// The user taps a push.
  void tap(PushMessage message) => _events?.opened(message);

  /// The service gives the device a new address.
  void renew(String? token) => _events?.token(token);
}

/// Push notifications for this app. There is one, [push].
class Push {
  Push._();

  PushCarrier _carrier = MemoryPush();
  final Cell<String?> _token = Cell<String?>(null);
  final Cell<PushMessage?> _last = Cell<PushMessage?>(null);
  final Cell<bool> _enabled = Cell<bool>(false);

  /// The carrier in use.
  PushCarrier get carrier => _carrier;

  /// The address of this device at the push service: what a server sends
  /// pushes to. Null until [enable] has succeeded, and it can change, so
  /// send it to your server from an `effect`:
  ///
  /// ```dart
  /// effect(() {
  ///   final String? token = push.token();
  ///   if (token != null && session.isOpen) saveDevice(token);
  /// });
  /// ```
  Readable<String?> get token => _token;

  /// The push that arrived last while the app was open, or null. Read it in
  /// a screen or an `effect` to show it, for instance with `toast`.
  Readable<PushMessage?> get last => _last;

  /// Whether pushes can arrive: the user allowed notifications and the
  /// device is registered.
  Readable<bool> get enabled => _enabled;

  PushEvents get _events => PushEvents(
    token: (String? token) {
      _token.set(token);
      if (token == null) {
        _enabled.set(false);
      }
    },
    arrived: _last.set,
    opened: (PushMessage message) {
      _last.set(message);
      noticeTapped(message.open);
    },
  );

  /// Asks the user to allow notifications, if they have not been asked, and
  /// registers the device. Answers whether pushes can now arrive.
  ///
  /// Ask at a moment the user understands why, such as after they turn on
  /// a reminder, not when the app starts.
  Future<bool> enable() async {
    // An example or a check is running: nothing may reach the system.
    if (isJournaling) {
      return true;
    }
    final Permission allowed = permission(PermissionKind.notifications);
    if (!allowed.allowed && !(await allowed.request()).allowed) {
      return false;
    }
    final String? token = await _carrier.register();
    _token.set(token);
    _enabled.set(token != null);
    return token != null;
  }

  /// Stops pushes to this device, as when the user signs out or turns them
  /// off. The permission the user gave stays.
  Future<void> disable() async {
    if (isJournaling) {
      return;
    }
    await _carrier.unregister();
    batch(() {
      _token.set(null);
      _enabled.set(false);
    });
  }

  /// Subscribes the device to [topic]. Not every service delivers by topic.
  Future<void> follow(String topic) async {
    if (!isJournaling) {
      await _carrier.follow(topic);
    }
  }

  /// Ends a subscription to [topic].
  Future<void> unfollow(String topic) async {
    if (!isJournaling) {
      await _carrier.unfollow(topic);
    }
  }

  Future<void> _use(PushCarrier carrier) async {
    _carrier = carrier;
    batch(() {
      _token.set(null);
      _last.set(null);
      _enabled.set(false);
    });
    await carrier.start(_events);
  }
}

/// Push notifications for this app.
final Push push = Push._();

/// Puts [carrier] behind [push]. Call it once in `main`, before `runApp`.
///
/// If the service cannot be reached the app keeps working without pushes,
/// and the function answers false.
Future<bool> usePush(PushCarrier carrier) async {
  try {
    await push._use(carrier);
    return true;
  } on Object {
    await push._use(MemoryPush());
    return false;
  }
}
