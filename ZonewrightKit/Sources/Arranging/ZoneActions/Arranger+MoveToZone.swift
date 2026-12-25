import DesktopKit
import ZoneModel

extension Arranger {
  func moveFocusedWindow(toZone number: Int, on displayID: DisplayID?) async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      guard let display = snapshot.display(displayID, for: window) else {
        return .nothingToDo(.noSuchDisplay)
      }
      guard let zones = layout(for: display)?.zones else {
        return .nothingToDo(.fullScreenSpace)
      }
      guard number >= 1, number <= zones.count else { return .nothingToDo(.noSuchZone) }
      let frame = spacedArea(of: display).frame(of: zones[number - 1])
      let results = await place([(window, frame)])
      return outcome(of: results[0], for: window.id)
    }
  }
}

extension DesktopSnapshot {
  /// The named display, or the one holding the window when none is named.
  fileprivate func display(_ id: DisplayID?, for window: Window) -> Display? {
    guard let id else { return displays.display(holding: window.frame) }
    return displays.first { $0.id == id }
  }
}
