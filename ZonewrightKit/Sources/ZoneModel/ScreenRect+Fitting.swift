extension ScreenRect {
  /// The smallest rectangle that covers all the given ones, or nil when there are none.
  public init?(around rects: [ScreenRect]) {
    guard let left = rects.map(\.x).min(), let top = rects.map(\.y).min(),
      let right = rects.map(\.right).max(), let bottom = rects.map(\.bottom).max()
    else { return nil }
    self.init(left: left, top: top, width: right - left, height: bottom - top)
  }

  /// Within a point on every side. Apps may round what they are given.
  public func matches(_ other: ScreenRect) -> Bool {
    hasOrigin(of: other) && hasSize(of: other)
  }

  public func hasSize(of other: ScreenRect) -> Bool {
    abs(width - other.width) < 1 && abs(height - other.height) < 1
  }

  public func hasOrigin(of other: ScreenRect) -> Bool {
    abs(x - other.x) < 1 && abs(y - other.y) < 1
  }

  var area: Double { width * height }

  /// The left and top edges count as inside and the right and bottom ones do not, so a point where
  /// two rectangles meet is in only one of them.
  public func contains(_ point: ScreenPoint) -> Bool {
    point.x >= x && point.x < right && point.y >= y && point.y < bottom
  }

  /// The area both rectangles cover, in square points.
  public func overlap(with other: ScreenRect) -> Double {
    let sharedWidth = min(right, other.right) - max(x, other.x)
    let sharedHeight = min(bottom, other.bottom) - max(y, other.y)
    return max(sharedWidth, 0) * max(sharedHeight, 0)
  }

  /// The same size, moved the shortest way to lie inside an area. A rectangle too large for the area
  /// lines up with its top-left corner.
  public func moved(inside area: ScreenRect) -> ScreenRect {
    ScreenRect(
      left: max(min(x, area.right - width), area.x),
      top: max(min(y, area.bottom - height), area.y),
      width: width, height: height)
  }

  /// The size of another rectangle, under a pointer that holds this one at `grip`: held at the same
  /// part of its width and as far below its top, in whole points. Where the new size is not that
  /// tall, it is held by its bottom edge instead, so it stays under the pointer.
  public func resized(
    toSizeOf other: ScreenRect, heldAt grip: ScreenPoint, under pointer: ScreenPoint
  ) -> ScreenRect {
    let along = (grip.x - x) / width
    // The bottom edge is outside a rectangle, so one point short of the height.
    let below = min(grip.y - y, other.height - 1)
    return ScreenRect(
      left: (pointer.x - along * other.width).rounded(), top: (pointer.y - below).rounded(),
      width: other.width, height: other.height)
  }

  /// The same size, with its top-left corner on that of another rectangle.
  public func moved(toOriginOf other: ScreenRect) -> ScreenRect {
    ScreenRect(left: other.x, top: other.y, width: width, height: height)
  }
}
