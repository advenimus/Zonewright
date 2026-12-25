import ZoneModel

/// A scene: an arrangement of open windows that can be restored later.
public struct SavedScene: Identifiable, Hashable, Sendable {
  public let id: SceneID
  public let name: String
  /// Whether restoring it opens the apps that have no window.
  public let opensMissingApps: Bool
  /// The windows of one app are in the order they are matched in.
  public let windows: [SceneWindow]

  package init(id: SceneID, name: String, opensMissingApps: Bool, windows: [SceneWindow]) {
    self.id = id
    self.name = name
    self.opensMissingApps = opensMissingApps
    self.windows = windows
  }
}

/// Where one window of a scene belongs. It holds no title.
public struct SceneWindow: Hashable, Sendable {
  public let app: AppID
  public let display: DisplayID
  /// The display's usable area when the window was saved.
  public let usableArea: ScreenRect
  /// Relative to the usable area.
  public let relative: FractionalRect
  public let absolute: ScreenRect
  /// The gap and margin of the zones it was in. Nil for a window that was in none.
  public let spacing: Spacing?

  public init(
    app: AppID, display: DisplayID, usableArea: ScreenRect, relative: FractionalRect,
    absolute: ScreenRect, spacing: Spacing? = nil
  ) {
    self.app = app
    self.display = display
    self.usableArea = usableArea
    self.relative = relative
    self.absolute = absolute
    self.spacing = spacing
  }
}
