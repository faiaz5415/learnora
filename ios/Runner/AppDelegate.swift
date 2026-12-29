import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LearnoraPaymentBrowser") {
      let channel = FlutterMethodChannel(
        name: "learnora/payment_browser",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "open" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let raw = call.arguments as? String,
              let url = URL(string: raw),
              url.scheme == "https", url.host != nil, url.user == nil else {
          result(false)
          return
        }
        UIApplication.shared.open(url, options: [:]) { opened in
          result(opened)
        }
      }
    }

    // UIDevice.model is intentionally used instead of the owner's device name.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LearnoraDeviceInfo") {
      let channel = FlutterMethodChannel(
        name: "learnora/device_info",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        if call.method == "getDeviceModel" {
          result(["manufacturer": "Apple", "model": UIDevice.current.model])
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
