import ApplicationServices
import ZoneModel

/// A window that was asked to move, watched until it stands still where it belongs.
///
/// Apps may answer before they have moved, or change their size again afterwards, so the frame has to
/// stay the same for a while.
struct SettlingWindow {
  private static let steadyTime = Duration.milliseconds(200)
  private static let longestWait = Duration.milliseconds(1000)

  private let window: AccessibilityElement
  private let target: ScreenRect
  private let usableArea: ScreenRect
  private let margin: Double
  /// Where the window was before it was asked.
  private let start: ScreenRect
  private let began = ContinuousClock.now
  private var frame: ScreenRect
  private var steadySince = ContinuousClock.now

  init(
    window: AccessibilityElement, target: ScreenRect, usableArea: ScreenRect, margin: Double,
    start: ScreenRect, frame: ScreenRect
  ) {
    self.window = window
    self.target = target
    self.usableArea = usableArea
    self.margin = margin
    self.start = start
    self.frame = frame
  }

  /// Looks where the window is, and moves it back on screen when it sticks out. Nil as long as it has
  /// yet to settle. Ask again after a short pause.
  mutating func look() throws(AccessibilityFailure) -> PlacementResult? {
    let latest = try window.frame()
    if latest != frame { steadySince = .now }
    frame = latest

    let resting = resting(frame)
    let isInPlace = frame.hasOrigin(of: resting)
    let isSteady = .now - steadySince >= Self.steadyTime
    if (isInPlace && isSteady) || .now - began >= Self.longestWait { return result }
    // Correct at once only a window that has arrived and sticks out. Any other may still be on its
    // way, and moving it again would send it to a place worked out from its old size.
    if !isInPlace, isSteady || frame.hasOrigin(of: target) {
      try window.move(to: resting.origin)
      steadySince = .now
    }
    return nil
  }

  private var result: PlacementResult {
    if frame.matches(target) { return .placed }
    let wasIgnored = frame == start && !frame.hasOrigin(of: resting(frame))
    return wasIgnored ? .refused : .adjusted(frame)
  }

  /// Where a window that kept its own size belongs.
  private func resting(_ frame: ScreenRect) -> ScreenRect {
    frame.matches(target)
      ? target : frame.moved(toOriginOf: target).moved(inside: usableArea, margin: margin)
  }
}
