import ZoneModel

/// The windows of some apps, those hidden with their app or minimized among them.
public struct AppWindows: Hashable, Sendable {
  /// In no particular order. A snapshot lists those of them that are on screen.
  public let windows: [Window]
  /// Those of the apps that are running and may not be controlled. Only their windows on screen are
  /// listed.
  public let denied: Set<AppID>

  public init(windows: [Window], denied: Set<AppID>) {
    self.windows = windows
    self.denied = denied
  }
}
