import ZoneModel

extension Collection<Display> {
  /// Left to right, then top to bottom: the order in which a display has a number.
  public var leftToRight: [Display] {
    sorted { ($0.usableArea.x, $0.usableArea.y) < ($1.usableArea.x, $1.usableArea.y) }
  }

  /// The display showing the largest part of a rectangle, or the first one when none shows any.
  public func display(holding frame: ScreenRect) -> Display? {
    self.max { $0.usableArea.overlap(with: frame) < $1.usableArea.overlap(with: frame) }
  }
}
