import 'dart:async';

import 'package:featherline/core.dart';
import 'package:featherline_push_firebase/featherline_push_firebase.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Firebase, played by the test.
class FakeLine implements FirebaseLine, FirebaseBackground {
  Future<void> Function(RemoteMessage message)? background;

  @override
  void whenClosed(Future<void> Function(RemoteMessage message) handler) => background = handler;

  final StreamController<String> renewed = StreamController<String>.broadcast(sync: true);
  final StreamController<RemoteMessage> front = StreamController<RemoteMessage>.broadcast(sync: true);
  final StreamController<RemoteMessage> taps = StreamController<RemoteMessage>.broadcast(sync: true);

  RemoteMessage? launch;
  String? address = 'fcm-token';
  String? apple;
  int opened = 0;
  int appleAsked = 0;
  bool forgotten = false;
  final Set<String> topics = <String>{};

  @override
  Future<void> open() async => opened++;

  @override
  Stream<String> get tokens => renewed.stream;

  @override
  Stream<RemoteMessage> get arriving => front.stream;

  @override
  Stream<RemoteMessage> get tapped => taps.stream;

  @override
  Future<RemoteMessage?> launchedBy() async => launch;

  @override
  Future<String?> token() async => address;

  @override
  Future<String?> appleToken() async {
    appleAsked++;
    return apple;
  }

  @override
  Future<void> forget() async => forgotten = true;

  @override
  Future<void> follow(String topic) async => topics.add(topic);

  @override
  Future<void> unfollow(String topic) async => topics.remove(topic);
}

final List<PushMessage> whileClosed = <PushMessage>[];

@pragma('vm:entry-point')
Future<void> closed(PushMessage push) async => whileClosed.add(push);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeLine firebase;
  late List<String> screens;

  setUp(() async {
    firebase = FakeLine();
    screens = <String>[];
    onNoticeTapped(screens.add);
    await usePermissions(
      MemoryPermissions(answers: const <PermissionKind, Access>{PermissionKind.notifications: Access.granted}),
    );
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    onNoticeTapped(null);
    await usePush(MemoryPush());
  });

  test('a push that arrives while the app is closed reaches the app\'s own function', () async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    whileClosed.clear();
    addTearDown(() {
      useStore(MemoryStore());
      useSecretStore(MemoryStore());
    });

    expect(await usePush(FirebaseCarrier.over(firebase, whenClosed: closed)), true);
    expect(firebase.background, same(firebasePushWhenClosed));

    // Firebase starts it on its own: nothing of the app is there.
    await firebase.background!(const RemoteMessage(data: <String, dynamic>{'open': '/roasts/12', 'batch': '12'}));
    expect(whileClosed.single.open, '/roasts/12');
    expect(whileClosed.single.data['batch'], '12');
  });

  test('without it nothing is started while the app is closed', () async {
    await usePush(FirebaseCarrier.over(firebase));
    expect(firebase.background, isNull);
  });

  test('a function that cannot run while the app is closed is refused when the carrier is made', () {
    expect(
      () => FirebaseCarrier.over(firebase, whenClosed: (PushMessage push) {}),
      throwsA(isA<ArgumentError>().having((ArgumentError e) => '${e.message}', 'message', contains('top of a file'))),
    );
  });

  test('a Firebase push becomes a Featherline push', () {
    final PushMessage message = pushFromFirebase(
      const RemoteMessage(
        notification: RemoteNotification(title: 'Roast ready', body: 'Kestrel, batch 12'),
        data: <String, dynamic>{'open': '/roasts/12', 'batch': '12'},
      ),
    );
    expect(message.title, 'Roast ready');
    expect(message.body, 'Kestrel, batch 12');
    expect(message.open, '/roasts/12');
    expect(message.data['batch'], '12');
  });

  test('a push with data only has no title and still opens its screen', () {
    final PushMessage message = pushFromFirebase(const RemoteMessage(data: <String, dynamic>{'open': '/inbox'}));
    expect(message.title, isNull);
    expect(message.open, '/inbox');
  });

  test('enabling gives the Firebase token', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(await usePush(FirebaseCarrier.over(firebase)), true);
    expect(firebase.opened, 1);
    expect(await push.enable(), true);
    expect(push.token(), 'fcm-token');
    expect(firebase.appleAsked, 0, reason: 'Android has no Apple address to wait for');
  });

  test('on iOS it waits for Apple before asking Firebase', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await usePush(FirebaseCarrier.over(firebase));
    Timer(const Duration(milliseconds: 300), () => firebase.apple = 'apns-token');
    expect(await push.enable(), true);
    expect(firebase.appleAsked, greaterThan(1));
    expect(push.token(), 'fcm-token');
  });

  test('on iOS a device Apple never answers is not enabled', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await usePush(FirebaseCarrier.over(firebase, appleWait: const Duration(milliseconds: 300)));
    expect(await push.enable(), false);
    expect(push.token(), isNull);
    expect(push.enabled(), false);
  });

  test('a renewed token replaces the old one', () async {
    await usePush(FirebaseCarrier.over(firebase));
    await push.enable();
    firebase.renewed.add('fcm-token-2');
    expect(push.token(), 'fcm-token-2');
  });

  test('a push while the app is in front is the last push and opens nothing', () async {
    await usePush(FirebaseCarrier.over(firebase));
    firebase.front.add(const RemoteMessage(notification: RemoteNotification(title: 'Roast ready')));
    expect(push.last()?.title, 'Roast ready');
    expect(screens, isEmpty);
  });

  test('a tapped push opens its screen', () async {
    await usePush(FirebaseCarrier.over(firebase));
    firebase.taps.add(const RemoteMessage(data: <String, dynamic>{'open': '/roasts/12'}));
    expect(screens, <String>['/roasts/12']);
  });

  test('the push whose tap started the app opens its screen', () async {
    firebase.launch = const RemoteMessage(data: <String, dynamic>{'open': '/roasts/7'});
    await usePush(FirebaseCarrier.over(firebase));
    expect(screens, <String>['/roasts/7']);
  });

  test('topics and turning off reach Firebase', () async {
    await usePush(FirebaseCarrier.over(firebase));
    await push.enable();
    await push.follow('roasts');
    expect(firebase.topics, <String>{'roasts'});
    await push.unfollow('roasts');
    expect(firebase.topics, isEmpty);
    await push.disable();
    expect(firebase.forgotten, true);
    expect(push.token(), isNull);
  });

  test('starting twice does not deliver a push twice', () async {
    final carrier = FirebaseCarrier.over(firebase);
    var arrived = 0;
    final events = PushEvents(token: (_) {}, arrived: (_) => arrived++, opened: (_) {});
    await carrier.start(events);
    await carrier.start(events);
    firebase.front.add(const RemoteMessage(data: <String, dynamic>{'n': '1'}));
    expect(arrived, 1);
    await carrier.stop();
    firebase.front.add(const RemoteMessage(data: <String, dynamic>{'n': '2'}));
    expect(arrived, 1);
  });
}
