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
