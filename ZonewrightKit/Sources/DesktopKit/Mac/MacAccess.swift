@preconcurrency import ApplicationServices
import ZoneModel

/// Reads the access a person grants in System Settings.
///
/// macOS can also be told to ask for access, but it shows that question only for apps with an
/// entitlement Zonewright does not have. Zonewright asks by itself instead.
///
/// Every answer is read fresh. Access can change at any moment, and macOS says not to cache it.
enum MacAccess {
  static var level: Access {
    guard AXIsProcessTrusted() else { return .none }
    return coversAllApps ? .allApps : .chosenApps
  }

  /// An app without a bundle identifier is covered only by access to all apps.
  static func covers(_ app: AppID?) -> Bool {
    guard #available(macOS 27.3, *), let app else { return coversAllApps }
    return isTrusted(for: app.rawValue as CFString)
  }

  /// Before macOS 27.3 access is one grant for all apps.
  private static var coversAllApps: Bool {
    guard #available(macOS 27.3, *) else { return AXIsProcessTrusted() }
    return isTrusted(for: kAXTrustedCheckTargetAllApplications)
  }

  @available(macOS 27.3, *)
  private static func isTrusted(for target: CFTypeRef) -> Bool {
    let options = [kAXTrustedCheckOptionTargetBundleIdentifier: target]
    return AXIsProcessTrustedWithOptions(options as CFDictionary)
  }
}
