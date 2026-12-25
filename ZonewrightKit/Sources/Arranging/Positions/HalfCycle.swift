import DesktopKit
import ZoneModel

/// Where the last half command left a window, so that repeating it gives the next size.
struct HalfCycle: Equatable {
  /// Shares of the display, in the order a repeated command gives them.
  static let shares = [1.0 / 2, 1.0 / 3, 2.0 / 3]

  let position: FixedPosition
  let window: WindowID
  /// The place of the last share given.
  let step: Int
  /// Where the window was left, or was asked to go as long as it is on its way.
  let placed: ScreenRect

  /// The next step for a window that is still where this left it, and nil for any other.
  func nextStep(for current: Window) -> Int? {
    guard current.id == window, current.frame.matches(placed) else { return nil }
    return (step + 1) % Self.shares.count
  }
}
