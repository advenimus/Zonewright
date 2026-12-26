import DesktopKit
import Library
import ZoneModel

/// Pointing at things in the panel and pressing them.
extension Arranger {
  /// Told of each move of the pointer, so only news may change the panel.
  public func pointInPanel(at spot: PanelSpot) {
    if panel?.spot == spot, panel?.isSpotFromKeys == false { return }
    setPanelSpot(spot, fromKeys: false)
  }

  /// The pointer left something. Where the arrows went since stays.
  public func stopPointingInPanel(at spot: PanelSpot) {
    guard panel?.spot == spot, panel?.isSpotFromKeys == false else { return }
    setPanelSpot(nil, fromKeys: false)
  }

  func setPanelSpot(_ spot: PanelSpot?, fromKeys: Bool) {
    panel?.spot = spot
    panel?.isSpotFromKeys = fromKeys
    panel?.explained = nil
  }

  /// Does what a key asks of the open panel, and gives what it chose when that is for the app to do.
  /// `banner` is the one that shows.
  public func pressInPanel(_ key: PanelKey, under banner: PanelBanner?) -> PanelChoice? {
    switch key {
    case .number(let number):
      let zones = zonesInPanel
      guard number >= 1, number <= zones.count else { return nil }
      return takeFromPanel(.zone(zones[number - 1].id), under: banner)
    case .arrow(let direction):
      moveInPanel(direction, rows: panelRows(under: banner))
      return nil
    case .confirm: return panel?.spot.flatMap { takeFromPanel($0, under: banner) }
    case .cancel:
      closePanel()
      return nil
    case .editLayouts: return takeFromPanel(.editLayouts, under: banner)
    case .settings: return takeFromPanel(.settings, under: banner)
    case .quit: return leavePanel(for: .quit)
    }
  }

  /// Presses something. It closes the panel first, unless the person is likely to go on in it.
  public func takeFromPanel(_ spot: PanelSpot, under banner: PanelBanner?) -> PanelChoice? {
    guard panel != nil else { return nil }
    let obstacle = obstacle(to: spot)
    panel?.explained = obstacle
    if let obstacle { return .explain(obstacle) }
    switch spot {
    case .banner:
      guard let banner else { return nil }
      lookedInto.insert(banner)
      return leavePanel(for: .fix(banner))
    case .display(let display):
      panel?.pickedDisplay = display
      panel?.lastZone = nil
      return nil
    case .zone(let zone): return command(placingIn: zone).map(runFromPanel)
    case .layout(let layout):
      return panelDisplay.map { runFromPanel(.showLayout(layout, $0.id)) }
    case .action(.fillLayout): return panelDisplay.map { runFromPanel(.fillDisplay($0.id)) }
    case .action(.gatherWindows): return runFromPanel(.gatherStrays)
    case .action(.resetZoneSizes): return runFromPanel(.resetZoneSizes)
    case .action(.focusMode): return runFromPanel(.toggleFocusMode)
    case .scene(let scene): return runFromPanel(.restoreScene(scene))
    case .newLayout: return leavePanel(for: .newLayout)
    case .editLayouts: return leavePanel(for: .editLayouts)
    case .settings: return leavePanel(for: .settings)
    case .more: return .more
    }
  }

  /// A command for the window that was in front when the panel opened.
  public func runFromPanel(_ command: Command) -> PanelChoice {
    let choice = PanelChoice.run(command, on: panel?.window?.id)
    if !command.keepsPanelOpen { closePanel() }
    return choice
  }

  /// Gives the panel's display the layout after the one it uses.
  public var nextLayoutInPanel: Command? {
    panelDisplay.map { .showLayout(layout(after: layoutOutsideFullScreen(on: $0)).id, $0.id) }
  }

  private func leavePanel(for choice: PanelChoice) -> PanelChoice {
    closePanel()
    return choice
  }

  /// Before the window in front is known, the command finds it by itself.
  private func command(placingIn zone: ZoneID) -> Command? {
    guard let display = panelDisplay, let index = zonesInPanel.firstIndex(where: { $0.id == zone })
    else { return nil }
    return panel?.window.map { .snap($0.id, [zone], display.id) }
      ?? .moveToZone(index + 1, display.id)
  }
}

extension Command {
  /// What shows in the panel, so that the person sees it and may go on.
  fileprivate var keepsPanelOpen: Bool {
    switch self {
    case .showLayout, .switchSpaceLayout, .switchWholeDisplay, .activateProfile, .toggleFocusMode:
      true
    default: false
    }
  }
}
