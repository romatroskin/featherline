import 'package:featherline/core.dart';
import 'package:featherline_notifications/featherline_notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final TestWidgetsFlutterBinding binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];
  Map<String, Object?>? launch;

  Map<Object?, Object?> argumentsOf(String method) =>
      calls.lastWhere((c) => c.method == method).arguments as Map<Object?, Object?>;

  setUp(() async {
    calls.clear();
    launch = null;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' => true,
        'getNotificationAppLaunchDetails' => launch,
        _ => null,
      };
    });
    await openStore(MemoryStore());
    await usePermissions(MemoryPermissions());
    onNoticeTapped(null);
  });

  tearDown(() => useNotifier(MemoryNotifier()));

  test('the same name always gives the same number, and it fits the system', () {
    expect(noticeNumber('todo-1'), noticeNumber('todo-1'));
    expect(noticeNumber('todo-1'), isNot(noticeNumber('todo-2')));
    for (final String id in <String>['', 'a', 'todo-1', 'x' * 500]) {
      expect(noticeNumber(id), inInclusiveRange(0, 0x7fffffff));
    }
  });

  testWidgets('notify shows a notification on the device', (WidgetTester tester) async {
    expect(await useDeviceNotifications(), true);
    expect(calls.map((c) => c.method), containsAll(<String>['initialize', 'getNotificationAppLaunchDetails']));

    expect(await notify('Buy milk', body: 'Oat, two cartons.', id: 'todo-1', open: '/todos/1'), true);
    final Map<Object?, Object?> shown = argumentsOf('show');
    expect(shown['id'], noticeNumber('todo-1'));
    expect(shown['title'], 'Buy milk');
    expect(shown['body'], 'Oat, two cartons.');
    expect(shown['payload'], '/todos/1');
  });

  testWidgets('a time schedules it, and cancelling removes it', (WidgetTester tester) async {
    await useDeviceNotifications();
    final DateTime at = DateTime.now().add(const Duration(hours: 3));
    expect(await notify('Call the dentist', at: at, id: 'todo-2'), true);
    final Map<Object?, Object?> scheduled = argumentsOf('zonedSchedule');
    expect(scheduled['id'], noticeNumber('todo-2'));
    expect(scheduled['title'], 'Call the dentist');
    expect(scheduled['timeZoneName'], anyOf('UTC', 'Etc/UTC'));
    final String moment = at.toUtc().toIso8601String().substring(0, 19);
    expect(scheduled['scheduledDateTime'], moment);

    await cancelNotice('todo-2');
    expect(argumentsOf('cancel')['id'], noticeNumber('todo-2'));
    await cancelAllNotices();
    expect(calls.last.method, 'cancelAll');
  });

  testWidgets('a tap opens the path the notification carries', (WidgetTester tester) async {
    await useDeviceNotifications();
    final opened = <String>[];
    onNoticeTapped(opened.add);

    await binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('didReceiveNotificationResponse', <String, Object?>{
          'notificationId': 1,
          'actionId': null,
          'input': null,
          'payload': '/todos/1',
          'notificationResponseType': 0,
        }),
      ),
      (_) {},
    );
    expect(opened, <String>['/todos/1']);
  });

  testWidgets('a notification that started the app opens its screen once the app is ready', (
    WidgetTester tester,
  ) async {
    launch = <String, Object?>{
      'notificationLaunchedApp': true,
      'notificationResponse': <String, Object?>{
        'notificationId': 1,
        'actionId': null,
        'input': null,
        'payload': '/todos/3',
        'notificationResponseType': 0,
      },
    };
    await useDeviceNotifications();
    final opened = <String>[];
    onNoticeTapped(opened.add);
    expect(opened, <String>['/todos/3']);
  });
}
