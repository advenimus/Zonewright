import DesktopKit
import ZoneModel

/// The part of a display that a window dragged to one of its edges gets.
enum EdgePart: Hashable {
  case fill
  case half(Side)
  case quarter(Corner)
}

/// Where a window lands when it is let go at the edge under the pointer.
struct EdgeTarget: Hashable {
  /// How near the pointer has to come. At the outer edges of the desktop it comes to a stop anyway.
  private static let reach = 6.0
  /// How far along an edge its corners go.
  private static let cornerReach = 120.0

  let display: DisplayID
  let part: EdgePart
  /// Whether the pointer can go on to another display here.
  let isBetweenDisplays: Bool

  /// Nil when the pointer is at no edge. The whole menu bar counts as the top one, as the windows
  /// stop below it.
  init?(at point: ScreenPoint, on display: Display, among displays: [Display]) {
    let bounds = display.bounds
    let left = point.x - bounds.x
    let right = bounds.width - left
    let top = point.y - bounds.y
    let bottom = bounds.height - top
    let isLeft = left < Self.reach
    let isRight = right < Self.reach
    let isTop = top < max(Self.reach, display.usableArea.y - bounds.y)
    let isBottom = bottom < Self.reach
    let side: Side? =
      if isLeft { .left } else if isRight { .right } else if isTop { .top } else if isBottom {
        .bottom
      } else { nil }
    guard let side else { return nil }

    self.display = display.id
    let corner = Self.corner(left: left, right: right, top: top, bottom: bottom)
    part =
      if let corner { .quarter(corner) } else if side == .top { .fill } else { .half(side) }
    let beyond = [
      isLeft ? ScreenPoint(x: bounds.x - 1, y: point.y) : nil,
      isRight ? ScreenPoint(x: bounds.x + bounds.width + 1, y: point.y) : nil,
      isTop ? ScreenPoint(x: point.x, y: bounds.y - 1) : nil,
      isBottom ? ScreenPoint(x: point.x, y: bounds.y + bounds.height + 1) : nil,
    ].compactMap(\.self)
    isBetweenDisplays = displays.contains { other in
      beyond.contains(where: other.bounds.contains)
    }
  }

  private static func corner(
    left: Double, right: Double, top: Double, bottom: Double
  ) -> Corner? {
    switch (left < cornerReach, right < cornerReach, top < cornerReach, bottom < cornerReach) {
    case (true, _, true, _): .topLeft
    case (_, true, true, _): .topRight
    case (true, _, _, true): .bottomLeft
    case (_, true, _, true): .bottomRight
    default: nil
    }
  }
}

extension SpacedArea {
  func frame(of part: EdgePart) -> ScreenRect {
    switch part {
    case .fill: inner
    case .half(let side): self.part(along: side, share: 0.5)
    case .quarter(let corner): quarter(corner)
    }
  }
}
