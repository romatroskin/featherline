/// Local notifications for Featherline.
///
/// ```dart
/// Future<void> main() async {
///   await useDeviceNotifications();
///   runApp(App(home: home));
/// }
/// ```
///
/// After that, `notify` from `package:featherline` reaches the device.
library;

import 'package:featherline/core.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// The number the system knows a notice by. The system wants a number and
/// Featherline uses names, so the name is hashed; the same name always gives
/// the same number.
int noticeNumber(String id) {
  // FNV-1a, kept to 31 bits so it fits a Java int.
  var hash = 0x811c9dc5;
  for (final int unit in id.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

/// Hands notifications to iOS, Android and macOS.
class DeviceNotifier implements Notifier {
  DeviceNotifier({
    this.androidIcon = '@mipmap/ic_launcher',
    this.channelId = 'default',
    this.channelName = 'Notifications',
  });

  /// The drawable Android shows in the status bar.
  final String androidIcon;

  /// The Android channel notices are posted to.
  final String channelId;

  /// The channel's name as the Android settings show it.
  final String channelName;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  /// Connects to the system. Also opens the screen of the notification that
  /// started the app, if one did.
  Future<void> start() async {
    // Permission is asked by `notify` through `permission(.notifications)`,
    // not here at start.
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      settings: InitializationSettings(
        android: AndroidInitializationSettings(androidIcon),
        iOS: darwin,
        macOS: darwin,
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) =>
          noticeTapped(response.payload),
    );
    final NotificationAppLaunchDetails? launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      noticeTapped(launch!.notificationResponse?.payload);
    }
  }

  NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(channelId, channelName),
    iOS: const DarwinNotificationDetails(),
    macOS: const DarwinNotificationDetails(),
  );

  @override
  Future<void> post(Notice notice) {
    final DateTime? at = notice.at;
    if (at == null) {
      return _plugin.show(
        id: noticeNumber(notice.id),
        title: notice.title,
        body: notice.body,
        notificationDetails: _details,
        payload: notice.open,
      );
    }
    return _plugin.zonedSchedule(
      id: noticeNumber(notice.id),
      title: notice.title,
      body: notice.body,
      // The moment is what matters, so it is given in UTC and needs no time
      // zone database.
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details,
      // Close to the time without asking for the exact-alarm permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: notice.open,
    );
  }

  @override
  Future<void> cancel(String id) => _plugin.cancel(id: noticeNumber(id));

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

/// Connects `notify` to the device. Call it once in `main`, before
/// `runApp`.
///
/// If the system cannot be reached, notifications stay in memory and the
/// app keeps working; the function then answers false.
Future<bool> useDeviceNotifications({
  String androidIcon = '@mipmap/ic_launcher',
  String channelId = 'default',
  String channelName = 'Notifications',
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final notifier = DeviceNotifier(
    androidIcon: androidIcon,
    channelId: channelId,
    channelName: channelName,
  );
  try {
    await notifier.start();
  } catch (_) {
    return false;
  }
  useNotifier(notifier);
  return true;
}
