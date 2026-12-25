import ApplicationServices
import ZoneModel

/// Asks one window to move.
struct WindowMover {
  let window: AccessibilityElement

  /// Asks without waiting for the window to arrive.
  func beginMove(
    to target: ScreenRect, within usableArea: ScreenRect, margin: Double
  ) throws(AccessibilityFailure) -> SettlingWindow {
    let start = try window.frame()
    try ask(for: target)
    return SettlingWindow(
      window: window, target: target, usableArea: usableArea, margin: margin,
      start: start, frame: try window.frame())
  }

  /// For a window the person is dragging. It is asked once and not waited for: a drag keeps moving
  /// it, so it never stands still, and putting it back would fight the person's hand.
  func moveHeld(to target: ScreenRect) throws(AccessibilityFailure) -> PlacementResult {
    try ask(for: target)

    let end = try window.frame()
    if end.hasSize(of: target) { return .placed }
    return .adjusted(end)
  }

  /// For a window at a divider the person is dragging, asked once and not waited for. `edge` stays
  /// where the target has it, at whatever size the window takes.
  func resizeHeld(
    to target: ScreenRect, keeping edge: ScreenEdge
  ) throws(AccessibilityFailure) -> PlacementResult {
    let start = try window.frame()
    // Windows grow to the right and down, which would take them over a neighbour if they were moved
    // only afterwards.
    let grows = target.width > start.width || target.height > start.height
    if grows, target.origin != start.origin { try window.move(to: target.origin) }
    try resizeIfPossible(to: target)
    let taken = try window.frame()
    let resting = taken.moved(to: edge, of: target)
    if resting.origin != taken.origin { try window.move(to: resting.origin) }

    let end = try window.frame()
    return end.matches(target) ? .placed : .adjusted(end)
  }

  /// Size comes first and last: macOS limits a window's size to the display it is on, which may
  /// not be the one it is moving to.
  private func ask(for target: ScreenRect) throws(AccessibilityFailure) {
    try resizeIfPossible(to: target)
    try window.move(to: target.origin)
    try resizeIfPossible(to: target)
  }

  private func resizeIfPossible(to target: ScreenRect) throws(AccessibilityFailure) {
    do {
      try window.resize(to: target)
    } catch .unsupported {
      // A window with a fixed size can still be moved.
    }
  }
}
