import 'dart:async';

import 'package:featherline/core.dart';
import 'package:featherline_push_onesignal/featherline_push_onesignal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

/// OneSignal, played by the test.
class FakeLine implements OneSignalLine {
  String? opened;
  void Function()? changed;
  void Function(OSNotification notification)? arriving;
  void Function(OSNotification notification)? tapped;
  int listens = 0;

  /// The ID OneSignal gives once the device opts in, and how long it takes.
  String? gives = 'subscription-1';
  Duration after = Duration.zero;

  final Set<String> tags = <String>{};

  @override
  String? id;

  @override
  bool optedIn = false;

  @override
  Future<void> open(String appId) async => opened = appId;

  @override
  void listen({
    required void Function() changed,
    required void Function(OSNotification notification) arriving,
    required void Function(OSNotification notification) tapped,
  }) {
    listens++;
    this.changed = changed;
    this.arriving = arriving;
    this.tapped = tapped;
  }

  @override
  void close() {
    changed = null;
    arriving = null;
    tapped = null;
  }

  @override
  Future<void> optIn() async {
    optedIn = true;
    Timer(after, () {
      id = gives;
      changed?.call();
    });
  }

  @override
  Future<void> optOut() async {
    optedIn = false;
    changed?.call();
  }

  @override
  Future<void> tag(String topic) async => tags.add(topic);

  @override
  Future<void> untag(String topic) async => tags.remove(topic);
}

OSNotification notice({String? title, String? body, Map<String, dynamic>? data}) =>
    OSNotification(<String, dynamic>{'notificationId': 'n-1', 'title': ?title, 'body': ?body, 'additionalData': ?data});

void main() {
  late FakeLine onesignal;
  late List<String> screens;

  setUp(() async {
    onesignal = FakeLine();
    screens = <String>[];
    onNoticeTapped(screens.add);
    await usePermissions(
      MemoryPermissions(answers: const <PermissionKind, Access>{PermissionKind.notifications: Access.granted}),
    );
  });

  tearDown(() async {
    onNoticeTapped(null);
    await usePush(MemoryPush());
  });

  test('a OneSignal push becomes a Featherline push', () {
    final PushMessage message = pushFromOneSignal(
      notice(title: 'Roast ready', body: 'Kestrel, batch 12', data: <String, dynamic>{'open': '/roasts/12', 'n': 12}),
    );
    expect(message.title, 'Roast ready');
    expect(message.body, 'Kestrel, batch 12');
    expect(message.open, '/roasts/12');
    expect(message.data['n'], 12);
  });

  test('a push with no additional data opens nothing', () {
    final PushMessage message = pushFromOneSignal(notice(title: 'Hello'));
    expect(message.open, isNull);
    expect(message.data, isEmpty);
  });

  test('starting connects to the app with the given ID', () async {
    expect(await usePush(OneSignalCarrier.over(onesignal, appId: 'app-42')), true);
    expect(onesignal.opened, 'app-42');
    expect(push.token(), isNull);
  });

  test('enabling opts in and gives the subscription ID', () async {
    onesignal.after = const Duration(milliseconds: 300);
    await usePush(OneSignalCarrier.over(onesignal));
    expect(await push.enable(), true);
    expect(onesignal.optedIn, true);
    expect(push.token(), 'subscription-1');
    expect(push.enabled(), true);
  });

  test('a device OneSignal gives no subscription is not enabled', () async {
    onesignal.gives = null;
    await usePush(OneSignalCarrier.over(onesignal, wait: const Duration(milliseconds: 300)));
    expect(await push.enable(), false);
    expect(push.token(), isNull);
  });

  test('a changed subscription replaces the token', () async {
    await usePush(OneSignalCarrier.over(onesignal));
    await push.enable();
    onesignal.id = 'subscription-2';
    onesignal.changed!();
    expect(push.token(), 'subscription-2');
  });

  test('pushes turned off at OneSignal turn push off in the app', () async {
    await usePush(OneSignalCarrier.over(onesignal));
    await push.enable();
    onesignal.optedIn = false;
    onesignal.changed!();
    expect(push.token(), isNull);
    expect(push.enabled(), false);
  });

  test('a push while the app is in front is the last push and opens nothing', () async {
    await usePush(OneSignalCarrier.over(onesignal));
    onesignal.arriving!(notice(title: 'Roast ready', data: <String, dynamic>{'open': '/roasts/12'}));
    expect(push.last()?.title, 'Roast ready');
    expect(screens, isEmpty);
  });

  test('a tapped push opens its screen', () async {
    await usePush(OneSignalCarrier.over(onesignal));
    onesignal.tapped!(notice(data: <String, dynamic>{'open': '/roasts/12'}));
    expect(screens, <String>['/roasts/12']);
  });

  test('a topic is a tag, and turning off opts out', () async {
    await usePush(OneSignalCarrier.over(onesignal));
    await push.enable();
    await push.follow('roasts');
    expect(onesignal.tags, <String>{'roasts'});
    await push.unfollow('roasts');
    expect(onesignal.tags, isEmpty);
    await push.disable();
    expect(onesignal.optedIn, false);
    expect(push.token(), isNull);
  });

  test('stopping stops the reports', () async {
    final carrier = OneSignalCarrier.over(onesignal);
    await usePush(carrier);
    carrier.stop();
    expect(onesignal.arriving, isNull);
    expect(onesignal.tapped, isNull);
  });
}
