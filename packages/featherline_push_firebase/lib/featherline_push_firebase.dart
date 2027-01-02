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
import 'dart:ui' show PluginUtilities;

import 'package:featherline/core.dart';
import 'package:featherline/featherline.dart' show apart, keepEntry, keptEntry;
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

/// The part of Firebase that starts the app's code while the app is not
/// running. Apart from [FirebaseLine] so that one stays as it was.
abstract interface class FirebaseBackground {
  /// Has [handler] run for a push that arrives while the app is behind or
  /// closed.
  void whenClosed(Future<void> Function(RemoteMessage message) handler);
}

/// What an app does with a push that arrives while it is behind or closed:
/// see [FirebaseCarrier.whenClosed].
typedef ClosedPush = FutureOr<void> Function(PushMessage push);

const String _entry = 'push.firebase';

/// What Firebase starts for a push that arrives while the app is behind or
/// closed. It finds the app's own function and runs it. Not for an app to
/// call.
@pragma('vm:entry-point')
Future<void> firebasePushWhenClosed(RemoteMessage message) async {
  final Function? entry = await keptEntry(_entry);
  if (entry is ClosedPush) {
    await apart(() => entry(pushFromFirebase(message)));
  }
}

// Firebase has two ways to address a device and an app uses one of them.
// The token way works with no further setup and is what `byInstallation:
// false` uses; Firebase marks its calls deprecated in favour of the
// installation way, which an app has to switch on in its platform files.
// ignore_for_file: deprecated_member_use

class _Firebase implements FirebaseLine, FirebaseBackground {
  _Firebase(this.options, {required this.byInstallation});

  final FirebaseOptions? options;
  final bool byInstallation;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<void> open() async {
    // The app may have started Firebase itself, for another of its services.
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
  }

  @override
  void whenClosed(Future<void> Function(RemoteMessage message) handler) =>
      FirebaseMessaging.onBackgroundMessage(handler);

  @override
  Stream<String> get tokens => byInstallation ? _messaging.onRegistered : _messaging.onTokenRefresh;

  @override
  Stream<RemoteMessage> get arriving => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get tapped => FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<RemoteMessage?> launchedBy() => _messaging.getInitialMessage();

  @override
  Future<String?> token() async {
    if (!byInstallation) {
      return _messaging.getToken();
    }
    // Registering answers through the stream, so listen before asking.
    final Future<String?> answer = _messaging.onRegistered.cast<String?>().first.timeout(
      const Duration(seconds: 30),
      onTimeout: () => null,
    );
    await _messaging.register();
    return answer;
  }

  @override
  Future<String?> appleToken() => _messaging.getAPNSToken();

  @override
  Future<void> forget() => byInstallation ? _messaging.unregister() : _messaging.deleteToken();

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
  ///
  /// Firebase addresses a device by a token, which works with no further
  /// setup, or by its installation's ID, which Firebase is moving to and an
  /// app switches on in its platform files. Pass [byInstallation] as true
  /// for an app that has switched it on; `push.token` is then that ID. The
  /// package's README has the setting.
  ///
  /// [whenClosed] is what the app does with a push that arrives while it is
  /// behind or closed: see the field.
  FirebaseCarrier({
    FirebaseOptions? options,
    bool byInstallation = false,
    this.appleWait = const Duration(seconds: 10),
    this.whenClosed,
  }) : _line = _Firebase(options, byInstallation: byInstallation) {
    _checkClosed();
  }

  /// A carrier over another [line], for tests.
  @visibleForTesting
  FirebaseCarrier.over(FirebaseLine line, {this.appleWait = const Duration(seconds: 10), this.whenClosed})
    : _line = line {
    _checkClosed();
  }

  /// Run for a push that arrives while the app is behind or closed, before
  /// anyone taps it: to save what it brought, or fetch what is new, so it
  /// is there when the app is opened.
  ///
  /// The system starts it on its own, without `main` and without a screen.
  /// So it is a function at the top of a file, marked
  /// `@pragma('vm:entry-point')`, and what it needs it makes ready itself.
  /// Saved state and secrets (`stored`, `secret`) are open, and what it
  /// saves is on the disk when it is done. The open app sees that the next
  /// time it starts.
  ///
  /// ```dart
  /// @pragma('vm:entry-point')
  /// Future<void> whenClosed(PushMessage push) async {
  ///   unread.update((int n) => n + 1);
  /// }
  ///
  /// await usePush(FirebaseCarrier(whenClosed: whenClosed));
  /// ```
  ///
  /// A push that arrives while the app is open still comes to `push.last`.
  /// The package's README says what a server has to send for iOS to start
  /// this at all.
  final ClosedPush? whenClosed;

  void _checkClosed() {
    final ClosedPush? closed = whenClosed;
    if (closed != null && PluginUtilities.getCallbackHandle(closed) == null) {
      throw ArgumentError.value(
        closed,
        'whenClosed',
        "has to be a function at the top of a file, marked @pragma('vm:entry-point'): it runs while the app is closed",
      );
    }
  }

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
    final ClosedPush? closed = whenClosed;
    final FirebaseLine line = _line;
    if (closed != null && !kIsWeb && line is FirebaseBackground) {
      await keepEntry(_entry, closed);
      line.whenClosed(firebasePushWhenClosed);
    }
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
