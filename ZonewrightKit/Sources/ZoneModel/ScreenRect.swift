/// A rectangle on the screen, in points.
///
/// This is the one place that fixes the coordinate convention for the whole app: the origin is the
/// top-left corner of the primary display and y grows downward, as in the accessibility API. AppKit
/// screen rectangles grow upward and must be flipped before they become a `ScreenRect`.
public struct ScreenRect: Hashable, Sendable {
  public let x: Double
  public let y: Double
  public let width: Double
  public let height: Double

  public init(x: Double, y: Double, width: Double, height: Double) throws {
    try requireFiniteRectangle(x: x, y: y, width: width, height: height)
    guard (x + width).isFinite, (y + height).isFinite else {
      throw GeometryError.notFinite
    }
    self.x = x
    self.y = y
    self.width = width
    self.height = height
  }

  /// The top-left corner.
  public var origin: ScreenPoint { ScreenPoint(x: x, y: y) }

  var right: Double { x + width }
  var bottom: Double { y + height }

  /// For numbers taken from rectangles that were already checked, so this cannot fail.
  init(left: Double, top: Double, width: Double, height: Double) {
    x = left
    y = top
    self.width = width
    self.height = height
  }
}
