/// How much room windows leave, in whole points.
public struct Spacing: Hashable, Sendable {
  public static let range = 0.0...40.0

  /// Between two windows side by side.
  public let gap: Double
  /// Along the edges of a display's usable area.
  public let margin: Double

  /// Takes the nearest whole number in range, and none for what is no number.
  public init(gap: Double = 0, margin: Double = 0) {
    self.gap = Self.inRange(gap)
    self.margin = Self.inRange(margin)
  }

  private static func inRange(_ value: Double) -> Double {
    guard value.isFinite else { return 0 }
    return min(max(value.rounded(), range.lowerBound), range.upperBound)
  }
}
