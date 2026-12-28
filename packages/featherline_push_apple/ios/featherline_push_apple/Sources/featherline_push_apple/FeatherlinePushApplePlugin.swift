import Flutter
import UIKit
import UserNotifications

/// Registers the device with Apple's push service and reports the device
/// token, arriving pushes and taps to Dart over one channel.
///
/// Dart calls `start`, `register` and `unregister`. This side calls `token`,
/// `arrived` and `opened`. Whatever happens before Dart has called `start`,
/// such as the tap that launched the app, waits until it does.
public class FeatherlinePushApplePlugin: NSObject, FlutterPlugin {
  private let channel: FlutterMethodChannel
  private var started = false
  private var showInFront = false
  private var waiting: [(method: String, payload: Any?)] = []
  private var registering: [FlutterResult] = []

  init(channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "featherline_push_apple", binaryMessenger: registrar.messenger())
    let instance = FeatherlinePushApplePlugin(channel: channel)
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.addApplicationDelegate(instance)
    instance.claimNotifications()
  }

  /// The system reports arriving pushes and taps to the notification
  /// center's delegate. Flutter's app delegate passes them on to every
  /// plugin, so it is made the delegate here unless the app chose its own.
  private func claimNotifications() {
    let center = UNUserNotificationCenter.current()
    guard center.delegate == nil, let app = UIApplication.shared.delegate as? NSObject else {
      return
    }
    let taps = #selector(
      UNUserNotificationCenterDelegate.userNotificationCenter(_:didReceive:withCompletionHandler:))
    if app.responds(to: taps) {
      center.delegate = unsafeBitCast(app, to: UNUserNotificationCenterDelegate.self)
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "start":
      let arguments = call.arguments as? [String: Any]
      showInFront = arguments?["showInFront"] as? Bool ?? false
      started = true
      let held = waiting
      waiting = []
      for one in held {
        channel.invokeMethod(one.method, arguments: one.payload)
      }
      result(nil)
    case "register":
      // Apple answers through the app delegate, below.
      registering.append(result)
      UIApplication.shared.registerForRemoteNotifications()
    case "unregister":
      UIApplication.shared.unregisterForRemoteNotifications()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func send(_ method: String, _ payload: Any?) {
    if started {
      channel.invokeMethod(method, arguments: payload)
    } else {
      waiting.append((method: method, payload: payload))
    }
  }

  private func answer(_ token: String?) {
    let asked = registering
    registering = []
    for result in asked {
      result(token)
    }
  }

  public func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    send("token", token)
    answer(token)
  }

  public func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    answer(nil)
  }

  /// A push as Dart receives it: what the system shows, and everything the
  /// server sent beside `aps`.
  private func describe(_ notification: UNNotification) -> [String: Any] {
    let content = notification.request.content
    var data: [String: Any] = [:]
    for (key, value) in content.userInfo {
      if let name = key as? String, name != "aps", JSONSerialization.isValidJSONObject([value]) {
        data[name] = value
      }
    }
    return ["title": content.title, "body": content.body, "data": data]
  }

  // Flutter passes these two to every plugin. Only pushes are answered
  // here; a notification the app scheduled itself belongs to another plugin.

  public func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    guard notification.request.trigger is UNPushNotificationTrigger else {
      return
    }
    send("arrived", describe(notification))
    completionHandler(showInFront ? [.banner, .list, .sound] : [])
  }

  public func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    guard response.notification.request.trigger is UNPushNotificationTrigger else {
      return
    }
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
      send("opened", describe(response.notification))
    }
    completionHandler()
  }
}
