import DesktopKit
import Foundation
import Library
import ZoneModel

/// The menu bar panel while it is open.
public struct MenuPanel: Hashable, Sendable {
  /// How many layouts, and how many scenes, stand beside each other.
  public static let columns = 3

  /// Tells one opening from the next.
  public let id = UUID()
  /// The display whose menu bar was clicked.
  let openedOn: DisplayID?

  /// The window that was in front, which what is chosen here is for. Nil until it was read, and when
  /// there is none.
  public internal(set) var window: Window?
  public internal(set) var hasReadWindow = false
  /// Whether the panel has taken the keys from the app in front.
  var hasKeys = false
  /// Whether Zonewright may move that window, where the person allows only chosen apps.
  var isWindowAllowed = true
  /// The display the person picked in the panel.
  var pickedDisplay: DisplayID?

  /// What the pointer rests on or the arrows went to, whichever came last.
  public internal(set) var spot: PanelSpot?
  /// Whether `spot` came from a key, which draws a ring around it.
  public internal(set) var isSpotFromKeys = false
  /// Why the last thing that was asked for cannot be done.
  public internal(set) var explained: PanelObstacle?
  /// The zone to go back to from the rows around the picture.
  var lastZone: ZoneID?

  init(openedOn: DisplayID?) {
    self.openedOn = openedOn
  }
}

/// Something in the panel that can be pointed at and pressed.
public enum PanelSpot: Hashable, Sendable {
  case banner
  case display(DisplayID)
  case zone(ZoneID)
  case layout(LayoutID)
  case newLayout
  case action(PanelAction)
  case scene(SceneID)
  case editLayouts
  case settings
  case more
}

/// The window actions that the panel has a button for, in the order it shows them.
public enum PanelAction: CaseIterable, Hashable, Sendable {
  case fillLayout
  case gatherWindows
  case resetZoneSizes
  case focusMode
}

/// Why something in the panel cannot be done now.
public enum PanelObstacle: Hashable, Sendable {
  case noAccess
  /// The display shows a full-screen window, whose Space has no zones.
  case fullScreen
  /// No window is in front that could be moved.
  case noWindow
  /// The library file cannot be written, so nothing can be added.
  case readOnly
}

/// What the app is to do about something that was chosen in the panel.
public enum PanelChoice: Hashable, Sendable {
  /// For the window that was in front when the panel opened.
  case run(Command, on: WindowID?)
  case explain(PanelObstacle)
  case fix(PanelBanner)
  case newLayout
  case editLayouts
  case settings
  /// Open the "..." menu.
  case more
  case quit
}
