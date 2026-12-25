extension Layout {
  /// The zone under a point on a display with the given usable area. Where zones overlap it is the
  /// smallest one, and of equal ones the one with the lowest number.
  public func zone(at point: ScreenPoint, in usableArea: ScreenRect) -> Zone? {
    zones
      .map { (zone: $0, frame: $0.frame(in: usableArea)) }
      .filter { $0.frame.contains(point) }
      .min { $0.frame.area < $1.frame.area }?
      .zone
  }
}
