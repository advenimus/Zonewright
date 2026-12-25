import DesktopKit

/// A window that was asked to take a frame and has yet to settle.
struct PlacementUnderWay: Sendable {
  let window: WindowID
  /// A higher number for the same window means that a later placement took over.
  let number: Int
  let result: PlacementResult
}
