extension ScreenPoint {
  /// More than an app shifts a window by rounding, and less than a hand notices.
  private static let leastMotion = 3.0

  /// Whether a window or the pointer has really been moved here. A shaky click moves both a little.
  package func isMoved(from other: ScreenPoint) -> Bool {
    distance(to: other) >= Self.leastMotion
  }
}
