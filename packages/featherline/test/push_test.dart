import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the user answers when asked to allow notifications.
Future<void> allow(Access answer) => usePermissions(MemoryPermissions(answers: {PermissionKind.notifications: answer}));

void main() {
  late MemoryPush service;
  final opened = <String>[];

  setUp(() async {
    await openStore(MemoryStore());
    await allow(Access.granted);
    service = MemoryPush();
    expect(await usePush(service), true);
    opened.clear();
    onNoticeTapped(opened.add);
  });

  tearDown(() => onNoticeTapped(null));

  test('before it is enabled there is no token and nothing is asked', () {
    expect(push.token(), isNull);
    expect(push.enabled(), false);
    expect(service.registered, false);
  });

  test('enable asks for permission, registers the device and gives its token', () async {
    expect(await push.enable(), true);
    expect(service.registered, true);
    expect(push.token(), 'sample-device-token');
    expect(push.enabled(), true);
  });

  test('when the user says no, the device is not registered', () async {
    await allow(Access.denied);
    expect(await push.enable(), false);
    expect(service.registered, false);
    expect(push.token(), isNull);
    expect(push.enabled(), false);
  });

  test('a push that arrives while the app is open is the last one', () async {
    var seen = 0;
    final Effect watching = effect(() {
      push.last();
      seen++;
    });
    service.deliver(const PushMessage(title: 'Roast ready', body: 'Kestrel, batch 12'));
    expect(push.last()?.title, 'Roast ready');
    expect(seen, 2);
    watching.dispose();
  });

  test('a tapped push opens the screen it names', () async {
    service.tap(PushMessage.fromData(const {'open': '/roasts/12', 'batch': 12}, title: 'Roast ready'));
    expect(opened, ['/roasts/12']);
    expect(push.last()?.data['batch'], 12);
  });

  test('a tapped push without a path opens nothing', () async {
    service.tap(const PushMessage(title: 'Hello'));
    service.tap(PushMessage.fromData(const {'open': ''}));
    expect(opened, isEmpty);
  });

  test('the token follows the service, and losing it turns pushes off', () async {
    await push.enable();
    service.renew('a-new-token');
    expect(push.token(), 'a-new-token');
    expect(push.enabled(), true);
    service.renew(null);
    expect(push.token(), isNull);
    expect(push.enabled(), false);
  });

  test('disable unregisters the device and forgets the token', () async {
    await push.enable();
    await push.follow('roasts');
    await push.disable();
    expect(service.registered, false);
    expect(service.topics, isEmpty);
    expect(push.token(), isNull);
    expect(push.enabled(), false);
  });

  test('topics are followed and unfollowed through the carrier', () async {
    await push.follow('roasts');
    await push.follow('orders');
    await push.unfollow('roasts');
    expect(service.topics, {'orders'});
  });

  test('a service without an address leaves pushes off', () async {
    await usePush(MemoryPush(address: null));
    expect(await push.enable(), false);
    expect(push.enabled(), false);
  });

  test('a carrier that cannot start leaves the app on the stand-in', () async {
    expect(await usePush(_Broken()), false);
    expect(push.carrier, isA<MemoryPush>());
    expect(await push.enable(), true);
  });
}

class _Broken extends MemoryPush {
  @override
  Future<void> start(PushEvents events) => throw StateError('no service');
}
