import Arranging
import KeyboardShortcuts
import Library
import ZoneModel

/// Something a person can do by shortcut or from the panel, mostly to the focused window.
struct WindowAction: Identifiable, Sendable {
  let name: KeyboardShortcuts.Name
  let title: String
  let command: Command
  /// What it was called, or listed under, before. The search of the settings still finds it by these.
  private(set) var earlierNames: [String] = []

  var id: String { name.rawValue }

  /// Focus Mode and display profiles move no window.
  var needsAccess: Bool {
    switch command {
    case .toggleFocusMode, .activateProfile: false
    default: true
    }
  }

  /// The shortcut is stored under `name`, so a name must never change. The library does not allow
  /// dots in names. Its default, if it has one, is in `DefaultShortcutSet`.
  private init(_ name: String, _ title: String, _ command: Command, was earlier: String? = nil) {
    self.name = KeyboardShortcuts.Name(name)
    self.title = title
    self.command = command
    earlierNames = earlier.map { [$0] } ?? []
  }

  func listed(under earlierGroup: String) -> WindowAction {
    var action = self
    action.earlierNames.append(earlierGroup)
    return action
  }
}

extension WindowAction {
  static let zones: [WindowAction] = (1...9).map { number in
    WindowAction(ShortcutName.moveToZone(number), "Zone \(number)", .moveToZone(number, nil))
  }

  /// A zone of one display, wherever the focused window is.
  static func zone(_ number: Int, on display: DisplayID, named displayName: String) -> WindowAction
  {
    WindowAction(
      ShortcutName.moveToZone(number, on: display), "Zone \(number) on \(displayName)",
      .moveToZone(number, display))
  }

  /// Gives the layout to the display of the focused window.
  static func switching(to layout: ZoneModel.Layout) -> WindowAction {
    WindowAction(
      ShortcutName.switchLayout(layout.id), "Use \(layout.name)",
      .switchLayout(layout.id, nil), was: "Switch to \(layout.name)")
  }

  static func restoring(_ scene: SavedScene) -> WindowAction {
    WindowAction(
      ShortcutName.restoreScene(scene.id), "Restore \(scene.name)", .restoreScene(scene.id))
  }

  static func activating(_ profile: DisplayProfile) -> WindowAction {
    WindowAction(
      ShortcutName.activateProfile(profile.id), "Switch to \(profile.name)",
      .activateProfile(profile.id), was: "Switch to Profile \(profile.name)")
  }

  /// Opens the palette, which then asks where the focused window goes.
  static let snapWindow = WindowAction(
    "showPalette", "Pick a zone by number", .showPalette, was: "Snap Window…")

  private static let steps = [
    WindowAction("stepLeft", "Step left", .step(.left)),
    WindowAction("stepRight", "Step right", .step(.right)),
    WindowAction("stepUp", "Step up", .step(.up)),
    WindowAction("stepDown", "Step down", .step(.down)),
  ]

  private static let expansions = [
    WindowAction("expandLeft", "Expand left", .expand(.left)),
    WindowAction("expandRight", "Expand right", .expand(.right)),
    WindowAction("expandUp", "Expand up", .expand(.up)),
    WindowAction("expandDown", "Expand down", .expand(.down)),
  ]

  /// The direction names the side that is given up.
  private static let reductions = [
    WindowAction("shrinkLeft", "Shrink from the left", .shrink(.left)),
    WindowAction("shrinkRight", "Shrink from the right", .shrink(.right)),
    WindowAction("shrinkUp", "Shrink from the top", .shrink(.up)),
    WindowAction("shrinkDown", "Shrink from the bottom", .shrink(.down)),
  ]

  private static let swaps = [
    WindowAction("swapLeft", "Swap left", .swap(.left)),
    WindowAction("swapRight", "Swap right", .swap(.right)),
    WindowAction("swapUp", "Swap up", .swap(.up)),
    WindowAction("swapDown", "Swap down", .swap(.down)),
  ]

  private static let cycling = [
    WindowAction("nextWindow", "Next window in the zone", .cycleWindows(.right)),
    WindowAction(
      "previousWindow", "Previous window in the zone", .cycleWindows(.left)),
  ]

  private static let halves = [
    WindowAction("leftHalf", "Left half", .position(.leftHalf)),
    WindowAction("rightHalf", "Right half", .position(.rightHalf)),
    WindowAction("topHalf", "Top half", .position(.topHalf)),
    WindowAction("bottomHalf", "Bottom half", .position(.bottomHalf)),
  ]

  private static let thirds = [
    WindowAction("firstThird", "First third", .position(.firstThird)),
    WindowAction("centerThird", "Center third", .position(.centerThird)),
    WindowAction("lastThird", "Last third", .position(.lastThird)),
  ]

  private static let sizes = [
    WindowAction(
      "fill", "Fill the display", .position(.fill), was: "Fill"),
    WindowAction("center", "Center", .position(.center)),
    WindowAction(
      "maximizeHeight", "Full height", .position(.maximizeHeight), was: "Maximize Height"),
    WindowAction(
      "maximizeWidth", "Full width", .position(.maximizeWidth), was: "Maximize Width"),
    WindowAction(
      "almostMaximize", "Almost fill", .position(.almostMaximize), was: "Almost Maximize"),
    WindowAction("larger", "Larger", .position(.larger)),
    WindowAction("smaller", "Smaller", .position(.smaller)),
    WindowAction(
      "restoreLast", "Put back", .position(.restoreLast), was: "Restore"),
  ]

  private static let displayMoves = [
    WindowAction(
      "previousDisplay", "Previous display", .moveToDisplay(.previous)),
    WindowAction("nextDisplay", "Next display", .moveToDisplay(.next)),
  ]

  static let nextLayout = WindowAction("cycleLayout", "Next layout", .cycleLayout)
  static let fillLayout = WindowAction(
    "fillLayout", "Fill the layout", .fillLayout, was: "Fill Layout")
  static let gatherWindows = WindowAction("gatherWindows", "Gather windows", .gatherStrays)
  static let resetZoneSizes = WindowAction(
    "resetZoneSizes", "Reset zone sizes", .resetZoneSizes)

  static let focusMode = WindowAction(
    "toggleFocusMode", "Focus Mode", .toggleFocusMode)

  /// The submenus of "Move window" in the panel.
  static let zoneMenus = [
    WindowActionGroup(title: "Step to Zone", actions: steps),
    WindowActionGroup(title: "Expand over Zone", actions: expansions),
    WindowActionGroup(title: "Shrink by Zone", actions: reductions),
    WindowActionGroup(title: "Swap Zones", actions: swaps),
  ]

  /// The actions that "Move window" lists itself, in the groups it shows.
  static let menuGroups = [
    WindowActionGroup(title: "Windows in a Zone", actions: cycling),
    WindowActionGroup(title: "Halves", actions: halves),
    WindowActionGroup(title: "Thirds", actions: thirds),
    WindowActionGroup(title: "Size and Place", actions: sizes),
    WindowActionGroup(title: "Move to Another Display", actions: displayMoves),
  ]
}

struct WindowActionGroup: Identifiable, Sendable {
  let title: String
  let actions: [WindowAction]

  var id: String { title }
}
