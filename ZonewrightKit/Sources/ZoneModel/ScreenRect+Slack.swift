extension ScreenRect {
  /// Whether another rectangle lies inside this one and leaves at most this much free on every side.
  /// Apps may round what they are given, so sticking out by less than a point still counts.
  public func holds(_ other: ScreenRect, leavingAtMost slack: Double) -> Bool {
    let margins = [
      other.x - x, other.y - y, right - other.right, bottom - other.bottom,
    ]
    return margins.allSatisfy { $0 > -1 && $0 <= slack }
  }
}
