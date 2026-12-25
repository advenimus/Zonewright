import Library
import ZoneModel

/// Why an app rule does not do what it says.
public enum AppRuleTrouble: Hashable, Sendable {
  case appNotHere
  case lostZone
  case missingDisplay
  case noAccess
}

extension Library {
  /// `hasNoAccess` is whether Zonewright may not move this app's windows.
  public func troubles(
    of rule: AppRule, connected: [DisplayID], hasNoAccess: Bool, isInstalled: Bool
  ) -> [AppRuleTrouble] {
    let app: [AppRuleTrouble] = isInstalled ? [] : [.appNotHere]
    guard case .place(_, let display) = rule.action else { return app }
    // Without a zone there is nothing for a display or access to matter to.
    guard !hasLostZone(rule) else { return app + [.lostZone] }
    return app + (connected.contains(display) ? [] : [.missingDisplay])
      + (hasNoAccess ? [.noAccess] : [])
  }
}
