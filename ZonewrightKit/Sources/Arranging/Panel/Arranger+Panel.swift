import DesktopKit
import ZoneModel

extension Arranger {
  /// `point` is where the menu bar was clicked. The panel shows that display when no window is in
  /// front.
  public func openPanel(at point: ScreenPoint?) {
    closePalette()
    closeGreenPicker()
    let clicked = displays.first { display in point.map(display.bounds.contains) == true }
    panel = MenuPanel(openedOn: clicked?.id)
  }

  public func closePanel() {
    if panel != nil { panel = nil }
  }

  /// Finds the window in front. What macOS itself says is known at once, and the app in front may say
  /// later that another of its windows has focus.
  public func readPanelWindow() async {
    guard let opening = panel?.id else { return }
    // Asked first, while the app still has the keys.
    async let answer = desktop.focusedWindow()
    await refreshDisplays()
    let front = await window(await desktop.frontWindow())
    guard panel?.id == opening else { return }
    panel?.window = front
    panel?.hasReadWindow = true

    let focused = await window(await answer)
    guard panel?.id == opening else { return }
    // An app that lost the keys to the panel can say that no window has focus.
    if focused != nil || panel?.hasKeys == false { panel?.window = focused }
  }

  /// From now on the panel has the keys, and not the app in front.
  public func panelTakesKeys() {
    panel?.hasKeys = true
  }

  private func window(_ id: WindowID?) async -> Window? {
    guard let id else { return nil }
    return await desktop.snapshot().windows.first { $0.id == id }
  }

  /// Finds out whether Zonewright may move the window in front, which may wait for its app.
  public func readPanelWindowAccess() async {
    guard access == .chosenApps, let opening = panel?.id, let window = panel?.window else { return }
    var isAllowed = false
    if let app = window.app { isAllowed = await !desktop.windows(of: [app]).denied.contains(app) }
    if panel?.id == opening { panel?.isWindowAllowed = isAllowed }
  }

  /// A shortcut works while the panel is open, and can move the window.
  func followPanelWindow() async {
    guard let opening = panel?.id, let window = panel?.window else { return }
    let frame = await desktop.frame(of: window.id)
    guard panel?.id == opening, frame != window.frame else { return }
    panel?.window = frame.map { Window(id: window.id, app: window.app, frame: $0) }
  }
}

/// What it shows.
extension Arranger {
  /// The display that the panel is about: the one picked in it, or else the one with the window in
  /// front.
  public var panelDisplay: Display? {
    guard let panel else { return nil }
    return displays.first { $0.id == panel.pickedDisplay }
      ?? panel.window.flatMap { displays.display(holding: $0.frame) }
      ?? displays.first { $0.id == panel.openedOn } ?? displays.first
  }

  /// The layout that the large picture shows instead of the one in use, while it is pointed at.
  public var layoutTriedInPanel: Layout? {
    guard case .layout(let id) = panel?.spot, let display = panelDisplay,
      layoutOutsideFullScreen(on: display).id != id
    else { return nil }
    return library.layouts.first { $0.id == id }
  }

  /// The zones of the layout in use, in the order of their numbers.
  var zonesInPanel: [Zone] {
    panelDisplay.map { layoutOutsideFullScreen(on: $0).zones } ?? []
  }

  /// The zones of the panel's display that the window in front is in.
  public var zonesOfPanelWindow: [ZoneID] {
    guard let window = panel?.window, let display = panelDisplay,
      displays.display(holding: window.frame)?.id == display.id
    else { return [] }
    let area = zonedArea(of: display)
    return area.zones(holding: zoneFrame(of: window, in: area))
  }

  /// Why something in the panel cannot be done now, or nil when it can.
  public func obstacle(to spot: PanelSpot) -> PanelObstacle? {
    let hasAccess = access.map { $0 != .none } ?? false
    switch spot {
    case .zone:
      guard hasAccess else { return .noAccess }
      if panelDisplay?.isFullScreen == true { return .fullScreen }
      return panel?.hasReadWindow == true && panel?.window == nil ? .noWindow : nil
    case .action(.fillLayout):
      guard hasAccess else { return .noAccess }
      return panelDisplay?.isFullScreen == true ? .fullScreen : nil
    case .action(.gatherWindows), .action(.resetZoneSizes), .scene:
      return hasAccess ? nil : .noAccess
    case .newLayout: return library.isReadOnly ? .readOnly : nil
    case .banner, .display, .layout, .action(.focusMode), .editLayouts, .settings, .more:
      return nil
    }
  }
}
