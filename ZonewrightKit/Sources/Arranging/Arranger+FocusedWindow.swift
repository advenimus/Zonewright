import DesktopKit
import ZoneModel

extension Arranger {
  /// The window that commands act on. The panel takes the keys from the window in front, whose app can
  /// then say that it has none, so while the panel is open this is the one it found.
  func focusedWindow() async -> WindowID? {
    if let window = Turn.window ?? panel?.window?.id { return window }
    return await desktop.focusedWindow()
  }

  /// Runs a keyboard command on the focused window, or says why there is none to act on. A window that
  /// is still on its way counts as arrived.
  func actOnFocusedWindow(
    _ action: (Window, DesktopSnapshot) async -> Outcome
  ) async -> Outcome {
    let focused = await focusedWindow()
    let snapshot = await plannedSnapshot()
    guard snapshot.access != .none else { return .needsAccess([]) }
    guard let window = snapshot.windows.first(where: { $0.id == focused }) else {
      return .nothingToDo(.noFocusedWindow)
    }
    return await action(window, snapshot)
  }

  /// Runs a command on the focused window and the area for windows on the display holding it.
  func actOnFocusedWindowAndArea(
    _ action: (Window, SpacedArea) async -> Outcome
  ) async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      guard let display = snapshot.displays.display(holding: window.frame) else {
        return .nothingToDo(.noSuchDisplay)
      }
      return await action(window, spacedArea(of: display))
    }
  }

  /// Places the focused window where `target` says, given the area for windows on the display holding
  /// it.
  func placeFocusedWindow(
    at target: (Window, SpacedArea) -> ScreenRect
  ) async -> Outcome {
    await actOnFocusedWindowAndArea { window, area in
      let results = await place([(window, target(window, area))])
      return outcome(of: results[0], for: window.id)
    }
  }
}
