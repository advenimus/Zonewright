import ZoneModel

/// What was on screen at one moment.
public struct DesktopSnapshot: Hashable, Sendable {
  public let access: Access
  public let displays: [Display]
  /// Ordinary windows, front to back. Floating panels, menus and the like are left out.
  public let windows: [Window]

  public init(access: Access, displays: [Display], windows: [Window]) {
    self.access = access
    self.displays = displays
    self.windows = windows
  }
}

/// Which apps' windows the user lets Zonewright control.
public enum Access: Hashable, Sendable {
  case none
  case chosenApps
  case allApps
}

public struct Display: Identifiable, Hashable, Sendable {
  public let id: DisplayID
  /// What macOS calls the display, for the person to tell it by. Never logged.
  public let name: String
  /// All of the display, menu bar and Dock included.
  public let bounds: ScreenRect
  /// The part not covered by the menu bar or the Dock.
  public let usableArea: ScreenRect
  /// The Space now showing, or nil when macOS does not let Spaces be read.
  public let currentSpace: SpaceID?
  /// All its Spaces, in the order of Mission Control. Empty when Spaces cannot be read.
  public let spaces: [Space]

  public init(
    id: DisplayID, name: String = "Display", bounds: ScreenRect, usableArea: ScreenRect,
    currentSpace: SpaceID?, spaces: [Space] = []
  ) {
    self.id = id
    self.name = name
    self.bounds = bounds
    self.usableArea = usableArea
    self.currentSpace = currentSpace
    self.spaces = spaces
  }

  /// Whether it now shows the Space of a full-screen window.
  public var isFullScreen: Bool {
    spaces.contains { $0.id == currentSpace && $0.isFullScreen }
  }
}

public struct Space: Identifiable, Hashable, Sendable {
  /// The same after a restart.
  public let id: SpaceID
  /// Whether it is the one macOS makes for a full-screen window.
  public let isFullScreen: Bool

  public init(id: SpaceID, isFullScreen: Bool = false) {
    self.id = id
    self.isFullScreen = isFullScreen
  }
}

/// Lasts only as long as the window is open.
public struct WindowID: Hashable, Sendable {
  public let rawValue: UInt32

  public init(rawValue: UInt32) {
    self.rawValue = rawValue
  }
}

public struct Window: Identifiable, Hashable, Sendable {
  public let id: WindowID
  /// Nil for an app without a bundle identifier.
  public let app: AppID?
  public let frame: ScreenRect

  public init(id: WindowID, app: AppID?, frame: ScreenRect) {
    self.id = id
    self.app = app
    self.frame = frame
  }
}
