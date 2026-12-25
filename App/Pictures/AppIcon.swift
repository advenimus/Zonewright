import AppKit
import SwiftUI
import UniformTypeIdentifiers
import ZoneModel

/// The icon of an app, or a plain one when the app is not on this Mac.
struct AppIcon: View {
  let app: AppID
  let size: Double

  var body: some View {
    Image(nsImage: app.icon)
      .resizable()
      .frame(width: size, height: size)
      .accessibilityHidden(true)
  }
}

extension AppID {
  /// The app's own icon, or a plain one when it is not on this Mac.
  @MainActor var icon: NSImage { AppIcons.shared.icon(of: self) }
}

/// Icons that were looked up, as macOS takes a while for each and views are drawn often.
@MainActor
private final class AppIcons {
  static let shared = AppIcons()

  private var kept: [AppID: NSImage] = [:]

  private init() {
    // One that was just installed or updated is opened before long.
    let launches = NSWorkspace.shared.notificationCenter
      .notifications(named: NSWorkspace.didLaunchApplicationNotification)
      .map { note in
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return app?.bundleIdentifier.map(AppID.init(rawValue:))
      }
    Task { [weak self] in
      for await app in launches {
        if let app { self?.kept[app] = nil }
      }
    }
  }

  func icon(of app: AppID) -> NSImage {
    if let icon = kept[app] { return icon }
    let workspace = NSWorkspace.shared
    let url = workspace.urlForApplication(withBundleIdentifier: app.rawValue)
    let icon = url.map { workspace.icon(forFile: $0.path) } ?? workspace.icon(for: .application)
    kept[app] = icon
    return icon
  }
}
