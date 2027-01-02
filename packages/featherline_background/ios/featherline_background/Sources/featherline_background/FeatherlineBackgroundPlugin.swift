import Flutter
import UIKit

/// Asks iOS for a little more time when the app is left while something is
/// still under way, and gives it back when that is over.
///
/// Dart calls `hold` when the first call to a server starts and `release`
/// when the last one ends. While held, iOS lets the app run for about half
/// a minute after it leaves the front, where it would otherwise stop it
/// within seconds. Asking while the app is in front costs nothing.
public class FeatherlineBackgroundPlugin: NSObject, FlutterPlugin {
  private var task: UIBackgroundTaskIdentifier = .invalid

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "featherline_background", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(FeatherlineBackgroundPlugin(), channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "hold":
      hold()
      result(nil)
    case "release":
      release()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func hold() {
    guard task == .invalid else {
      return
    }
    // When the time runs out the system says so, and it has to be given
    // back at once or the app is ended.
    task = UIApplication.shared.beginBackgroundTask(withName: "featherline.calls") { [weak self] in
      self?.release()
    }
  }

  private func release() {
    guard task != .invalid else {
      return
    }
    UIApplication.shared.endBackgroundTask(task)
    task = .invalid
  }
}
