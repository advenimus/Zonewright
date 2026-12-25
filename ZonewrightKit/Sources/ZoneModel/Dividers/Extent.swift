/// A stretch of points along one direction.
struct Extent: Hashable, Sendable {
  let start: Double
  let end: Double

  var length: Double { end - start }

  /// Apps may round what they are given, so sharing less than a point does not count.
  func overlaps(_ other: Extent) -> Bool {
    min(end, other.end) - max(start, other.start) >= 1
  }

  func contains(_ position: Double) -> Bool {
    position >= start && position < end
  }

  /// The part both cover, or nil when they do not overlap.
  func shared(with other: Extent) -> Extent? {
    guard overlaps(other) else { return nil }
    return Extent(start: max(start, other.start), end: min(end, other.end))
  }

  /// What is left of this once the others are cut out of it.
  func cut(by others: [Extent]) -> [Extent] {
    others.reduce([self]) { pieces, other in
      pieces.flatMap { piece in
        [
          Extent(start: piece.start, end: min(piece.end, other.start)),
          Extent(start: max(piece.start, other.end), end: piece.end),
        ].filter { $0.length > 0 }
      }
    }
  }
}

extension [Extent] {
  /// Those that lie no farther apart than `hole` as one.
  func joined(over hole: Double) -> [Extent] {
    sorted { $0.start < $1.start }.reduce(into: []) { joined, next in
      if let last = joined.last, next.start - last.end <= hole {
        joined[joined.count - 1] = Extent(start: last.start, end: Swift.max(last.end, next.end))
      } else {
        joined.append(next)
      }
    }
  }
}

extension ScreenRect {
  init(across: Extent, along: Extent, of axis: DividerAxis) {
    let (horizontal, vertical) = axis == .vertical ? (across, along) : (along, across)
    self.init(
      left: horizontal.start, top: vertical.start, width: horizontal.length,
      height: vertical.length)
  }
}

extension ScreenPoint {
  func position(along axis: DividerAxis) -> Double {
    axis == .vertical ? y : x
  }
}

extension ScreenRect {
  /// How far the rectangle reaches from one side of such a line to the other.
  func extent(across axis: DividerAxis) -> Extent {
    switch axis {
    case .vertical: Extent(start: x, end: right)
    case .horizontal: Extent(start: y, end: bottom)
    }
  }

  /// How far the rectangle reaches in the direction such a line runs.
  func extent(along axis: DividerAxis) -> Extent {
    switch axis {
    case .vertical: Extent(start: y, end: bottom)
    case .horizontal: Extent(start: x, end: right)
    }
  }
}
