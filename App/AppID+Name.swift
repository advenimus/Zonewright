import AppKit
import ZoneModel

extension AppID {
  /// What the person calls the app, or nil when it is neither running nor installed. Never logged.
  var appName: String? {
    let running = NSRunningApplication.runningApplications(withBundleIdentifier: rawValue)
    if let name = running.first?.localizedName { return name }
    let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: rawValue)
    return url.map { FileManager.default.displayName(atPath: $0.path) }
  }
}
