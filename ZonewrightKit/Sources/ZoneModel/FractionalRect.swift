/// A rectangle stored as fractions of a display's usable area, measured from its top-left corner.
public struct FractionalRect: Hashable, Sendable {
  public let x: Double
  public let y: Double
  public let width: Double
  public let height: Double

  public init(x: Double, y: Double, width: Double, height: Double) throws {
    try requireFiniteRectangle(x: x, y: y, width: width, height: height)
    let horizontal = try Self.clamped(start: x, length: width)
    let vertical = try Self.clamped(start: y, length: height)
    self.x = horizontal.start
    self.y = vertical.start
    self.width = horizontal.length
    self.height = vertical.length
  }

  /// Far below a point on any display, and far above the error of adding fractions such as 1/9. A
  /// start or a size below it is none, which also keeps out numbers too small to be saved.
  private static let tolerance = 1e-9

  private static func clamped(
    start: Double, length: Double
  ) throws -> (start: Double, length: Double) {
    guard start >= -tolerance, start + length <= 1 + tolerance else {
      throw GeometryError.outsideUsableArea
    }
    let start = start < tolerance ? 0 : start
    let length = min(length, 1 - start)
    guard length >= tolerance else {
      throw GeometryError.emptySize
    }
    return (start, length)
  }
}
