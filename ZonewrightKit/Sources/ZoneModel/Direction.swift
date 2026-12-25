public enum Direction: Hashable, Sendable {
  case left
  case right
  case up
  case down
}

/// Centres closer than this, along an axis, count as level on it.
let leastCenterStep = 1.0

extension ScreenRect {
  /// How far along a direction the side facing that way is. Larger is further that way.
  func reach(_ direction: Direction) -> Double {
    switch direction {
    case .left: -x
    case .right: right
    case .up: -y
    case .down: bottom
    }
  }

  /// Whether neither centre lies in any direction from the other.
  func sharesCenter(with other: ScreenRect) -> Bool {
    abs(center.x - other.center.x) < leastCenterStep
      && abs(center.y - other.center.y) < leastCenterStep
  }

  /// How far another rectangle's centre lies in a direction, seen from this one's. Negative when it
  /// lies the other way.
  func distance(_ direction: Direction, toCenterOf other: ScreenRect) -> Double {
    switch direction {
    case .left: center.x - other.center.x
    case .right: other.center.x - center.x
    case .up: center.y - other.center.y
    case .down: other.center.y - center.y
    }
  }

  /// Whether another rectangle is level with this one, seen along a direction, by more than a sliver.
  func isBeside(_ other: ScreenRect, along direction: Direction) -> Bool {
    let leastShare = 0.1
    let isSideways = direction == .left || direction == .right
    let shared =
      isSideways
      ? min(bottom, other.bottom) - max(y, other.y) : min(right, other.right) - max(x, other.x)
    let shorter = isSideways ? min(height, other.height) : min(width, other.width)
    return shared > shorter * leastShare
  }

  func distanceToCenter(of other: ScreenRect) -> Double {
    center.distance(to: other.center)
  }

  public var center: ScreenPoint { ScreenPoint(x: x + width / 2, y: y + height / 2) }
}
