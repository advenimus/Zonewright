import Foundation

extension ScreenRect {
  /// Where to bring a window that less than half of shows on these usable areas: the same size, moved
  /// the shortest way into the nearest one, within its margin where it fits there. Nil when enough of it shows, or there is nowhere to move it.
  public func broughtBack(into areas: [SpacedArea]) -> ScreenRect? {
    guard areas.reduce(0, { $0 + overlap(with: $1.usableArea) }) < area / 2,
      let nearest = areas.min(by: {
        distanceFromCenter(to: $0.usableArea) < distanceFromCenter(to: $1.usableArea)
      })
    else { return nil }
    let frame = moved(inside: nearest.usableArea, margin: nearest.spacing.margin)
    return frame == self ? nil : frame
  }

  private func distanceFromCenter(to other: ScreenRect) -> Double {
    let (centerX, centerY) = (x + width / 2, y + height / 2)
    return hypot(
      centerX - min(max(centerX, other.x), other.right),
      centerY - min(max(centerY, other.y), other.bottom))
  }
}
