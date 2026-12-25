import ZoneModel

/// What came of bringing a hidden or minimized window back.
public enum RevealResult: Hashable, Sendable {
  /// The window is on screen.
  case shown
  case refused
  case needsAccess(AppID?)
  case gone
}
