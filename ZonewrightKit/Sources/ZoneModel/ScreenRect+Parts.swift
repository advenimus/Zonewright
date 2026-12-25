/// A side of a display.
public enum Side: Hashable, Sendable {
  case left
  case right
  case top
  case bottom
}

public enum Corner: Hashable, Sendable {
  case topLeft
  case topRight
  case bottomLeft
  case bottomRight
}

/// One of three equal parts of a display, counted from its left or top.
public enum Third: Int, Hashable, Sendable {
  case first
  case center
  case last
}

extension ScreenRect {
  /// A column when this area is at least as wide as it is tall, and a row otherwise.
  public func part(_ third: Third) -> ScreenRect {
    let index = Double(third.rawValue)
    let share = (index / 3)...((index + 1) / 3)
    return width >= height ? part(x: share, y: 0...1) : part(x: 0...1, y: share)
  }

  /// The middle 90 percent of this area, each way.
  public var almostMaximized: ScreenRect {
    part(x: 0.05...0.95, y: 0.05...0.95)
  }

  /// The part of this area that covers a share of it, along one side.
  public func part(along side: Side, share: Double) -> ScreenRect {
    switch side {
    case .left: part(x: 0...share, y: 0...1)
    case .right: part(x: (1 - share)...1, y: 0...1)
    case .top: part(x: 0...1, y: 0...share)
    case .bottom: part(x: 0...1, y: (1 - share)...1)
    }
  }

  public func quarter(_ corner: Corner) -> ScreenRect {
    let isLeft = corner == .topLeft || corner == .bottomLeft
    let isTop = corner == .topLeft || corner == .topRight
    return part(x: isLeft ? 0...0.5 : 0.5...1, y: isTop ? 0...0.5 : 0.5...1)
  }

  /// The part of this area between two fractions of its width and two of its height.
  ///
  /// Edges, not sizes, are rounded to whole points, so neighbouring parts meet without a gap. A part
  /// thinner than a point still gets one.
  func part(x columns: ClosedRange<Double>, y rows: ClosedRange<Double>) -> ScreenRect {
    let left = wholePoint(x + columns.lowerBound * width)
    let right = wholePoint(x + columns.upperBound * width)
    let top = wholePoint(y + rows.lowerBound * height)
    let bottom = wholePoint(y + rows.upperBound * height)
    return ScreenRect(
      left: left, top: top, width: max(right - left, 1), height: max(bottom - top, 1))
  }
}

/// Adding fractions leaves tiny errors. The allowance rounds an edge that falls on a half point the
/// same way for both parts that share it.
func wholePoint(_ value: Double) -> Double {
  let allowance = 1.0 / 1024
  return (value + 0.5 + allowance).rounded(.down)
}
