extension Divider {
  /// How far along a drag the edge at the line has come in a frame the window took.
  public func distance(reachedBy frame: ScreenRect, for id: ID) -> Double {
    if let rect = before[id] {
      return frame.extent(across: axis).end - rect.extent(across: axis).end
    }
    guard let rect = after[id] else { return 0 }
    return frame.extent(across: axis).start - rect.extent(across: axis).start
  }

  /// The side that stays in place while the line is dragged.
  public func keptEdge(of id: ID) -> ScreenEdge {
    switch axis {
    case .vertical: before[id] == nil ? .right : .left
    case .horizontal: before[id] == nil ? .bottom : .top
    }
  }

  /// Those on the other side that a window would cover, or leave a gap to, if it moved alone.
  public func facing(_ id: ID) -> Set<ID> {
    Set(meetings.filter { $0.before == id }.map(\.after))
      .union(meetings.filter { $0.after == id }.map(\.before))
  }
}

extension ScreenRect {
  /// The width for a vertical line, the height for a horizontal one.
  public func length(across axis: DividerAxis) -> Double {
    extent(across: axis).length
  }

  /// To the right or down when `distance` is positive.
  public func moved(by distance: Double, across axis: DividerAxis) -> ScreenRect {
    let across = extent(across: axis)
    return ScreenRect(
      across: Extent(start: across.start + distance, end: across.end + distance),
      along: extent(along: axis), of: axis)
  }
}

extension ScreenPoint {
  /// How far this is to the right of another point for a vertical line, or below it for a horizontal
  /// one.
  public func distance(from other: ScreenPoint, across axis: DividerAxis) -> Double {
    axis == .vertical ? x - other.x : y - other.y
  }
}
