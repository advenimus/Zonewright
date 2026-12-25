import ZoneModel

extension Arranger {
  /// Moves the divider whose handle is shown by some points, right or down when positive, for those
  /// who move it without a drag.
  public func stepDivider(by distance: Double) {
    guard let handle = dividerHandle else { return }
    let middle = ScreenPoint(
      x: handle.frame.x + handle.frame.width / 2, y: handle.frame.y + handle.frame.height / 2)
    grabDivider(at: middle)
    dragDivider(
      to: handle.axis == .vertical
        ? ScreenPoint(x: middle.x + distance, y: middle.y)
        : ScreenPoint(x: middle.x, y: middle.y + distance))
    releaseDivider()
  }
}
