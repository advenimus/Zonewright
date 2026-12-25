import AppKit

/// A page of System Settings that a person may be sent to.
public enum SystemSettingsPage: String {
  /// Where a person gives access.
  case accessibility = "com.apple.preference.security?Privacy_Accessibility"
  /// Where the switches for window tiling are.
  case desktopAndDock = "com.apple.Desktop-Settings.extension"

  public func open() {
    guard let url = URL(string: "x-apple.systempreferences:\(rawValue)"),
      NSWorkspace.shared.open(url)
    else {
      Log.desktop.error("System Settings did not open.")
      return
    }
  }
}
