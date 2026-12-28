/// Push notifications for Featherline through Firebase Cloud Messaging.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await usePush(FirebaseCarrier(options: DefaultFirebaseOptions.currentPlatform));
///   runApp(App(home: home));
/// }
/// ```
///
/// After that, `push` from `package:featherline` reaches the device.
library;

import 'dart:async';

import 'package:featherline/core.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// What [FirebaseCarrier] needs from Firebase. The carrier talks to Firebase
/// only through this, so a test can stand in for the service.
abstract interface class FirebaseLine {
  /// Connects to Firebase.
  Future<void> open();

  /// The device's address, each time the service changes it.
  Stream<String> get tokens;

  /// Pushes that arrive while the app is in front.
  Stream<RemoteMessage> get arriving;

  /// Pushes the user taps while the app is running behind.
  Stream<RemoteMessage> get tapped;

  /// The push whose tap started the app, if one did.
  Future<RemoteMessage?> launchedBy();

  /// The device's address at Firebase.
  Future<String?> token();

  /// The device's address at Apple, which Firebase needs first on Apple's
  /// systems. Null until Apple has answered.
  Future<String?> appleToken();

  /// Forgets the device's address.
  Future<void> forget();

  /// Starts delivering [topic] to this device.
  Future<void> follow(String topic);

  /// Stops delivering [topic] to this device.
  Future<void> unfollow(String topic);
}

class _Firebase implements FirebaseLine {
  _Firebase(this.options);

  final FirebaseOptions? options;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<void> open() async {
    // The app may have started Firebase itself, for another of its services.
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
  }

  @override
  Stream<String> get tokens => _messaging.onTokenRefresh;

  @override
  Stream<RemoteMessage> get arriving => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get tapped => FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<RemoteMessage?> launchedBy() => _messaging.getInitialMessage();

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Future<String?> appleToken() => _messaging.getAPNSToken();

  @override
  Future<void> forget() => _messaging.deleteToken();

  @override
  Future<void> follow(String topic) => _messaging.subscribeToTopic(topic);

  @override
  Future<void> unfollow(String topic) => _messaging.unsubscribeFromTopic(topic);
}

/// A Firebase push as Featherline sees it: the title and body the system
/// shows, and the data, where `open` names the screen a tap opens.
PushMessage pushFromFirebase(RemoteMessage message) => PushMessage.fromData(
  Map<String, Object?>.of(message.data),
  title: message.notification?.title,
  body: message.notification?.body,
);

/// Delivers pushes through Firebase Cloud Messaging on iOS, Android and
/// macOS. Hand one to `usePush` in `main`.
class FirebaseCarrier implements PushCarrier {
  /// A carrier for the Firebase project in [options], the
  /// `DefaultFirebaseOptions.currentPlatform` that `flutterfire configure`
  /// writes. Leave [options] out when the app starts Firebase itself or
  /// keeps its settings in the platform files.
  FirebaseCarrier({FirebaseOptions? options, this.appleWait = const Duration(seconds: 10)})
    : _line = _Firebase(options);

  /// A carrier over another [line], for tests.
  @visibleForTesting
  FirebaseCarrier.over(FirebaseLine line, {this.appleWait = const Duration(seconds: 10)}) : _line = line;

  /// How long [register] waits for Apple to give the device its address
  /// before it gives up. Apple answers within a second or two on a device
  /// that can receive pushes, and never on one that cannot.
  final Duration appleWait;

  final FirebaseLine _line;
  final List<StreamSubscription<Object?>> _listening = <StreamSubscription<Object?>>[];

  static bool get _onApple =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS);

  @override
  Future<void> start(PushEvents events) async {
    await _line.open();
    await stop();
    _listening
      ..add(_line.tokens.listen(events.token))
      ..add(_line.arriving.listen((RemoteMessage message) => events.arrived(pushFromFirebase(message))))
      ..add(_line.tapped.listen((RemoteMessage message) => events.opened(pushFromFirebase(message))));
    final RemoteMessage? first = await _line.launchedBy();
    if (first != null) {
      events.opened(pushFromFirebase(first));
    }
  }

  /// Stops listening to Firebase. Starting again listens anew.
  Future<void> stop() async {
    for (final StreamSubscription<Object?> one in _listening) {
      await one.cancel();
    }
    _listening.clear();
  }

  @override
  Future<String?> register() async {
    if (_onApple && !await _appleReady()) {
      return null;
    }
    return _line.token();
  }

  /// Firebase has no address to give on Apple's systems until Apple has
  /// given its own, which takes a moment after the user allows
  /// notifications.
  Future<bool> _appleReady() async {
    final DateTime giveUp = DateTime.now().add(appleWait);
    while (await _line.appleToken() == null) {
      if (!DateTime.now().isBefore(giveUp)) {
        return false;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return true;
  }

  @override
  Future<void> unregister() => _line.forget();

  @override
  Future<void> follow(String topic) => _line.follow(topic);

  @override
  Future<void> unfollow(String topic) => _line.unfollow(topic);
}
