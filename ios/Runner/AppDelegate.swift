import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "com.galarmy.galarmy/config",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "hasGoogleSignInConfig" {
        let clientId = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String
        let hasClientId = clientId != nil && !clientId!.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let urlTypes = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        let hasReversedScheme = urlTypes.contains { entry in
          let schemes = entry["CFBundleURLSchemes"] as? [String] ?? []
          return schemes.contains { $0.hasPrefix("com.googleusercontent.apps.") }
        }
        result(hasClientId && hasReversedScheme)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
