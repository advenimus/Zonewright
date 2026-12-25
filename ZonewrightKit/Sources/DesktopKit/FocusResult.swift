import ZoneModel

public enum FocusResult: Hashable, Sendable {
  case focused
  case refused
  /// Nil for an app without a bundle identifier, which needs access to all apps.
  case needsAccess(AppID?)
  case gone
}
