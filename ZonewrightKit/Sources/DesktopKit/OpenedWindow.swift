import ZoneModel

/// A window that an app has just opened.
public struct OpenedWindow: Hashable, Sendable {
  /// An app that starts has opened all it will once this long has passed since its last window.
  public static let startingAppSettles = Duration.seconds(2)

  public let window: WindowID
  /// Nil for an app without a bundle identifier.
  public let app: AppID?
  /// Whether the app is still starting, when it also brings back the windows it had last time.
  public let isAppStarting: Bool

  public init(window: WindowID, app: AppID?, isAppStarting: Bool) {
    self.window = window
    self.app = app
    self.isAppStarting = isAppStarting
  }
}
