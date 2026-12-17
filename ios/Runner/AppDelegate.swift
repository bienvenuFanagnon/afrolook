
import UIKit
import Flutter
import flutter_downloader

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    FlutterDownloaderPlugin.setPluginRegistrantCallback(registerPlugins)
    registerAppIconChannel()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

extension AppDelegate {
  /// Icône de l'application (Noël...) : « default » = icône normale, « noel » = AppIconNoel, « an » = AppIconAn (ajoutées dans Assets.xcassets).
  func registerAppIconChannel() {
    guard let messenger = self.registrar(forPlugin: "AfrolookAppIcon")?.messenger() else { return }
    let channel = FlutterMethodChannel(name: "afrolook/app_icon", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "current":
        switch UIApplication.shared.alternateIconName {
        case "AppIconNoel": result("noel")
        case "AppIconAn": result("an")
        default: result("default")
        }
      case "set":
        guard UIApplication.shared.supportsAlternateIcons else { result(false); return }
        let args = call.arguments as? [String: Any]
        let name = args?["name"] as? String ?? "default"
        let iconName: String? = (name == "noel") ? "AppIconNoel" : ((name == "an") ? "AppIconAn" : nil)
        UIApplication.shared.setAlternateIconName(iconName) { error in
          if let error = error {
            result(FlutterError(code: "ICON_ERROR", message: error.localizedDescription, details: nil))
          } else {
            result(true)
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

private func registerPlugins(registry: FlutterPluginRegistry) {
    if (!registry.hasPlugin("FlutterDownloaderPlugin")) {
       FlutterDownloaderPlugin.register(with: registry.registrar(forPlugin: "FlutterDownloaderPlugin")!)
    }
}


// import UIKit
// import Flutter
//
// @UIApplicationMain
// @objc class AppDelegate: FlutterAppDelegate {
//   override func application(
//     _ application: UIApplication,
//     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
//   ) -> Bool {
//     GeneratedPluginRegistrant.register(with: self)
//     return super.application(application, didFinishLaunchingWithOptions: launchOptions)
//   }
//
//   override func application(
//     _ application: UIApplication,
//     handleEventsForBackgroundURLSession identifier: String,
//     completionHandler: @escaping () -> Void
//   ) {
//     completionHandler()
//   }
// }
