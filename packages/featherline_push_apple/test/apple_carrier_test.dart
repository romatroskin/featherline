import 'dart:async';

import 'package:featherline/core.dart';
import 'package:featherline_push_apple/featherline_push_apple.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final TestDefaultBinaryMessenger messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// What Dart asked the iOS side, in order.
  late List<MethodCall> asked;

  /// What the iOS side answers when asked to register.
  late Future<String?> Function() registers;
  late List<String> screens;

  /// As if the iOS side reported something.
  Future<void> fromIos(String method, Object? arguments) => messenger.handlePlatformMessage(
    AppleCarrier.channel.name,
    const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
    (_) {},
  );

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    asked = <MethodCall>[];
    registers = () async => 'a1b2c3';
    screens = <String>[];
    onNoticeTapped(screens.add);
    messenger.setMockMethodCallHandler(AppleCarrier.channel, (MethodCall call) async {
      asked.add(call);
      return call.method == 'register' ? registers() : null;
    });
    await usePermissions(
      MemoryPermissions(answers: const <PermissionKind, Access>{PermissionKind.notifications: Access.granted}),
    );
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    onNoticeTapped(null);
    messenger.setMockMethodCallHandler(AppleCarrier.channel, null);
    await usePush(MemoryPush());
  });

  test('a report from iOS becomes a Featherline push', () {
    final PushMessage message = pushFromApple(<Object?, Object?>{
      'title': 'Roast ready',
      'body': 'Kestrel, batch 12',
      'data': <Object?, Object?>{'open': '/roasts/12', 'batch': 12},
    });
    expect(message.title, 'Roast ready');
    expect(message.body, 'Kestrel, batch 12');
    expect(message.open, '/roasts/12');
    expect(message.data['batch'], 12);
  });

  test('a silent push has no title or body', () {
    final PushMessage message = pushFromApple(<Object?, Object?>{
      'title': '',
      'body': '',
      'data': <Object?, Object?>{},
    });
    expect(message.title, isNull);
    expect(message.body, isNull);
    expect(message.open, isNull);
  });

  test('starting tells iOS whether to show pushes in front', () async {
    expect(await usePush(AppleCarrier(showInFront: true)), true);
    expect(asked.single.method, 'start');
    expect(asked.single.arguments, <String, Object?>{'showInFront': true});
  });

  test('enabling gives the device token', () async {
    await usePush(AppleCarrier());
    expect(await push.enable(), true);
    expect(push.token(), 'a1b2c3');
    expect(asked.map((MethodCall call) => call.method), <String>['start', 'register']);
  });

  test('a device Apple gives no token is not enabled', () async {
    registers = () async => null;
    await usePush(AppleCarrier());
    expect(await push.enable(), false);
    expect(push.enabled(), false);
  });

  test('a device Apple never answers is not enabled', () async {
    registers = () => Completer<String?>().future;
    await usePush(AppleCarrier(wait: const Duration(milliseconds: 300)));
    expect(await push.enable(), false);
  });

  test('a new token from iOS replaces the old one', () async {
    await usePush(AppleCarrier());
    await push.enable();
    await fromIos('token', 'd4e5f6');
    expect(push.token(), 'd4e5f6');
  });

  test('a push while the app is in front is the last push and opens nothing', () async {
    await usePush(AppleCarrier());
    await fromIos('arrived', <String, Object?>{
      'title': 'Roast ready',
      'body': '',
      'data': <String, Object?>{'open': '/roasts/12'},
    });
    expect(push.last()?.title, 'Roast ready');
    expect(screens, isEmpty);
  });

  test('a tapped push opens its screen', () async {
    await usePush(AppleCarrier());
    await fromIos('opened', <String, Object?>{
      'title': 'Roast ready',
      'body': '',
      'data': <String, Object?>{'open': '/roasts/12'},
    });
    expect(screens, <String>['/roasts/12']);
  });

  test('turning off unregisters the device', () async {
    await usePush(AppleCarrier());
    await push.enable();
    await push.disable();
    expect(asked.last.method, 'unregister');
    expect(push.token(), isNull);
  });

  test('topics are refused, with the reason', () async {
    await usePush(AppleCarrier());
    await expectLater(push.follow('roasts'), throwsA(isA<UnsupportedError>()));
    await expectLater(push.unfollow('roasts'), throwsA(isA<UnsupportedError>()));
  });

  test('off iOS it does nothing and push stays off', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await usePush(AppleCarrier()), true);
    expect(await push.enable(), false);
    expect(asked, isEmpty);
  });
}
