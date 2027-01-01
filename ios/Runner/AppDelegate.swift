import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // google_maps_flutter needs the SDK provisioned with the API key here —
    // the GMSApiKey entry in Info.plist alone does nothing on iOS, unlike
    // Android's manifest meta-data equivalent. Read from Info.plist so the
    // key still has a single source of truth.
    if let apiKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String {
      GMSServices.provideAPIKey(apiKey)
    }
    GeneratedPluginRegistrant.register(with: self)
    registerBackupChannel()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Offline library files can be downloaded again, so they must not go to iCloud / device backups.
  private func registerBackupChannel() {
    guard let registrar = self.registrar(forPlugin: "EdudeenBackup") else { return }
    FlutterMethodChannel(name: "edudeen/backup", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, result in
        guard call.method == "excludeFromBackup", let path = call.arguments as? String else {
          result(FlutterMethodNotImplemented)
          return
        }
        var url = URL(fileURLWithPath: path, isDirectory: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        do {
          try url.setResourceValues(values)
          result(nil)
        } catch {
          result(FlutterError(code: "exclude_failed", message: error.localizedDescription, details: nil))
        }
      }
  }
}
