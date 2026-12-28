/// Push notifications for Featherline straight from Apple's push service.
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await usePush(AppleCarrier());
///   runApp(App(home: home));
/// }
/// ```
///
/// After that, `push` from `package:featherline` reaches the device.
library;

import 'dart:async';

import 'package:featherline/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A push as the iOS side of this package reports it: `title`, `body`, and
/// `data`, which is everything the server sent beside `aps`.
PushMessage pushFromApple(Object? payload) {
  final Map<Object?, Object?> all = payload is Map ? payload : const <Object?, Object?>{};
  String? text(Object? value) => value is String && value.isNotEmpty ? value : null;
  final Object? data = all['data'];
  return PushMessage.fromData(
    <String, Object?>{
      if (data is Map)
        for (final MapEntry<Object?, Object?> entry in data.entries) '${entry.key}': entry.value,
    },
    title: text(all['title']),
    body: text(all['body']),
  );
}

/// Delivers pushes straight from Apple's push service on iOS, with no other
/// service in the app. Hand one to `usePush` in `main`.
///
/// `push.token` is the device token, in hexadecimal, that your server hands
/// to Apple. Apple's service has no topics of its own, so `push.follow` is
/// not supported: keep who follows what on your server.
///
/// On any other platform this carrier does nothing and `push.enable()`
/// answers false.
class AppleCarrier implements PushCarrier {
  /// A carrier for Apple's push service.
  ///
  /// A push that arrives while the app is in front is left to the app, in
  /// `push.last`, as with every carrier. Pass [showInFront] as true to have
  /// the system show it as well.
  AppleCarrier({this.showInFront = false, this.wait = const Duration(seconds: 10)});

  /// Whether the system also shows a push that arrives while the app is in
  /// front.
  final bool showInFront;

  /// How long [register] waits for Apple to give the device its token
  /// before it gives up.
  final Duration wait;

  /// The channel to the iOS side.
  @visibleForTesting
  static const MethodChannel channel = MethodChannel('featherline_push_apple');

  static bool get _onIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<void> start(PushEvents events) async {
    if (!_onIos) {
      return;
    }
    channel.setMethodCallHandler((MethodCall call) async {
      switch (call.method) {
        case 'token':
          events.token(call.arguments as String?);
        case 'arrived':
          events.arrived(pushFromApple(call.arguments));
        case 'opened':
          events.opened(pushFromApple(call.arguments));
      }
    });
    await channel.invokeMethod<void>('start', <String, Object?>{'showInFront': showInFront});
  }

  @override
  Future<String?> register() async {
    if (!_onIos) {
      return null;
    }
    try {
      return await channel.invokeMethod<String>('register').timeout(wait, onTimeout: () => null);
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> unregister() async {
    if (_onIos) {
      await channel.invokeMethod<void>('unregister');
    }
  }

  @override
  Future<void> follow(String topic) => throw UnsupportedError(
    "Apple's push service has no topics. Keep who follows '$topic' on your server and send to each device token.",
  );

  @override
  Future<void> unfollow(String topic) => throw UnsupportedError(
    "Apple's push service has no topics. Keep who follows '$topic' on your server and send to each device token.",
  );
}
