/// Push notifications for Featherline through OneSignal.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await usePush(OneSignalCarrier('your-onesignal-app-id'));
///   runApp(App(home: home));
/// }
/// ```
///
/// After that, `push` from `package:featherline` reaches the device.
library;

import 'dart:async';

import 'package:featherline/core.dart';
import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

/// What [OneSignalCarrier] needs from OneSignal. The carrier talks to
/// OneSignal only through this, so a test can stand in for the service.
abstract interface class OneSignalLine {
  /// Connects to the OneSignal app with this ID.
  Future<void> open(String appId);

  /// Starts reporting: [changed] when the device's subscription changes,
  /// [arriving] for a push while the app is in front, [tapped] for one the
  /// user taps, also the one whose tap started the app.
  void listen({
    required void Function() changed,
    required void Function(OSNotification notification) arriving,
    required void Function(OSNotification notification) tapped,
  });

  /// Stops reporting.
  void close();

  /// The ID of this device's subscription, which a server sends to. Null
  /// until OneSignal has given one.
  String? get id;

  /// Whether pushes are on for this device at OneSignal.
  bool get optedIn;

  /// Turns pushes on for this device.
  Future<void> optIn();

  /// Turns pushes off for this device.
  Future<void> optOut();

  /// Tags this device with [topic].
  Future<void> tag(String topic);

  /// Takes the tag [topic] off this device.
  Future<void> untag(String topic);
}

class _OneSignal implements OneSignalLine {
  _OneSignal({required this.showInFront});

  final bool showInFront;

  OnPushSubscriptionChangeObserver? _changed;
  OnNotificationWillDisplayListener? _arriving;
  OnNotificationClickListener? _tapped;

  @override
  Future<void> open(String appId) => OneSignal.initialize(appId);

  @override
  void listen({
    required void Function() changed,
    required void Function(OSNotification notification) arriving,
    required void Function(OSNotification notification) tapped,
  }) {
    close();
    void onChanged(OSPushSubscriptionChangedState _) => changed();
    void onArriving(OSNotificationWillDisplayEvent event) {
      if (!showInFront) {
        event.preventDefault();
      }
      arriving(event.notification);
    }

    void onTapped(OSNotificationClickEvent event) => tapped(event.notification);

    _changed = onChanged;
    _arriving = onArriving;
    _tapped = onTapped;
    OneSignal.User.pushSubscription.addObserver(onChanged);
    OneSignal.Notifications.addForegroundWillDisplayListener(onArriving);
    OneSignal.Notifications.addClickListener(onTapped);
  }

  @override
  void close() {
    if (_changed case final OnPushSubscriptionChangeObserver changed) {
      OneSignal.User.pushSubscription.removeObserver(changed);
    }
    if (_arriving case final OnNotificationWillDisplayListener arriving) {
      OneSignal.Notifications.removeForegroundWillDisplayListener(arriving);
    }
    if (_tapped case final OnNotificationClickListener tapped) {
      OneSignal.Notifications.removeClickListener(tapped);
    }
    _changed = null;
    _arriving = null;
    _tapped = null;
  }

  @override
  String? get id => OneSignal.User.pushSubscription.id;

  @override
  bool get optedIn => OneSignal.User.pushSubscription.optedIn ?? false;

  @override
  Future<void> optIn() => OneSignal.User.pushSubscription.optIn();

  @override
  Future<void> optOut() => OneSignal.User.pushSubscription.optOut();

  @override
  Future<void> tag(String topic) => OneSignal.User.addTagWithKey(topic, '1');

  @override
  Future<void> untag(String topic) => OneSignal.User.removeTag(topic);
}

/// A OneSignal push as Featherline sees it: the title and body the system
/// shows, and its additional data, where `open` names the screen a tap
/// opens.
PushMessage pushFromOneSignal(OSNotification notification) => PushMessage.fromData(
  Map<String, Object?>.of(notification.additionalData ?? const <String, dynamic>{}),
  title: notification.title,
  body: notification.body,
);

/// Delivers pushes through OneSignal on iOS and Android. Hand one to
/// `usePush` in `main`.
///
/// `push.token` is the ID of the device's OneSignal subscription, and a
/// topic is a OneSignal tag.
class OneSignalCarrier implements PushCarrier {
  /// A carrier for the OneSignal app with [appId], from the app's *Keys &
  /// IDs* page at OneSignal.
  ///
  /// A push that arrives while the app is in front is left to the app, in
  /// `push.last`, as with every carrier. Pass [showInFront] as true to have
  /// the system show it as well.
  OneSignalCarrier(this.appId, {bool showInFront = false, this.wait = const Duration(seconds: 10)})
    : _line = _OneSignal(showInFront: showInFront);

  /// A carrier over another [line], for tests.
  @visibleForTesting
  OneSignalCarrier.over(OneSignalLine line, {this.appId = 'test-app', this.wait = const Duration(seconds: 10)})
    : _line = line;

  /// The OneSignal app pushes come from.
  final String appId;

  /// How long [register] waits for OneSignal to give the device its
  /// subscription before it gives up.
  final Duration wait;

  final OneSignalLine _line;

  String? get _address => _line.optedIn ? _line.id : null;

  @override
  Future<void> start(PushEvents events) async {
    await _line.open(appId);
    _line.listen(
      changed: () => events.token(_address),
      arriving: (OSNotification notification) => events.arrived(pushFromOneSignal(notification)),
      tapped: (OSNotification notification) => events.opened(pushFromOneSignal(notification)),
    );
  }

  /// Stops listening to OneSignal. Starting again listens anew.
  void stop() => _line.close();

  @override
  Future<String?> register() async {
    await _line.optIn();
    // The subscription arrives a moment after opting in, the first time.
    final DateTime giveUp = DateTime.now().add(wait);
    while (_address == null) {
      if (!DateTime.now().isBefore(giveUp)) {
        return null;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return _address;
  }

  @override
  Future<void> unregister() => _line.optOut();

  @override
  Future<void> follow(String topic) => _line.tag(topic);

  @override
  Future<void> unfollow(String topic) => _line.untag(topic);
}
