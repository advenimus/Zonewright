import ZoneModel

/// Access a command was missing, which the person can be asked for.
public enum AccessRequest: Hashable, Sendable {
  case app(AppID)
  /// Several apps that one command needs, such as a scene.
  case apps([AppID])
  /// For an app without a bundle identifier, which cannot be allowed by itself.
  case allApps
}
