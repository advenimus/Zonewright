extension Layout {
  /// Drags the given edges of a zone. An edge stops at the display and at the smallest size.
  public func resizingZone(
    _ id: ZoneID, _ edges: ZoneEdges, by offset: FractionalOffset, rules: EditRules
  ) -> Layout {
    let guides = guides(for: id, rules: rules)
    return changingZone(id) { zone in
      let columns = zone.bounds.columns.resized(
        start: edges.contains(.left), end: edges.contains(.right), by: offset.x,
        minimum: rules.minimum.width, guides: guides.columns)
      let rows = zone.bounds.rows.resized(
        start: edges.contains(.top), end: edges.contains(.bottom), by: offset.y,
        minimum: rules.minimum.height, guides: guides.rows)
      return zone.with(bounds: FractionalRect(columns: columns, rows: rows))
    }
  }
}

extension Span {
  /// Whichever end is nearer a line snaps to it.
  fileprivate func moved(by delta: Double, guides: Guides) -> Span {
    guard delta != 0 else { return self }
    let corrections = [start, end].compactMap { guides.correction(for: $0 + delta) }
    let correction = corrections.min { abs($0) < abs($1) } ?? 0
    let moved = (start + delta + correction).held(between: 0, and: 1 - length)
    return Span(start: moved, end: moved + length)
  }

  /// An edge that is not moved along this axis stays exactly where it is, even off the grid.
  fileprivate func resized(
    start movesStart: Bool, end movesEnd: Bool, by delta: Double, minimum: Double, guides: Guides
  ) -> Span {
    guard delta != 0 else { return self }
    // A zone already thinner than the minimum may stay as it is.
    let shortest = min(minimum, length)
    var span = self
    if movesStart {
      span.start = guides.snapped(start + delta).held(between: 0, and: end - shortest)
    }
    if movesEnd {
      span.end = guides.snapped(end + delta).held(between: span.start + shortest, and: 1)
    }
    return span
  }
}

extension Double {
  func held(between lowest: Double, and highest: Double) -> Double {
    Swift.max(lowest, Swift.min(self, highest))
  }
}

extension Layout {
  /// Moves a zone without changing its size. It stops at the display.
  public func movingZone(_ id: ZoneID, by offset: FractionalOffset, rules: EditRules) -> Layout {
    let guides = guides(for: id, rules: rules)
    return changingZone(id) { zone in
      let columns = zone.bounds.columns.moved(by: offset.x, guides: guides.columns)
      let rows = zone.bounds.rows.moved(by: offset.y, guides: guides.rows)
      return zone.with(bounds: FractionalRect(columns: columns, rows: rows))
    }
  }
}
