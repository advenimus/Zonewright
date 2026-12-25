public enum SplitAxis: Hashable, Sendable {
  case leftAndRight
  case topAndBottom
}

extension Layout {
  /// Halves a zone. The zone keeps the left or top half, and the other half takes the next number.
  /// Nil when there is no such zone, or a half would be smaller than the smallest size.
  public func splittingZone(_ id: ZoneID, _ axis: SplitAxis, rules: EditRules) -> Layout? {
    guard let index = zones.firstIndex(where: { $0.id == id }) else { return nil }
    let zone = zones[index]
    let sideways = axis == .leftAndRight
    let span = sideways ? zone.bounds.columns : zone.bounds.rows
    let minimum = sideways ? rules.minimum.width : rules.minimum.height
    guard span.length / 2 >= minimum - Span.tolerance else { return nil }
    let middle = span.start + span.length / 2
    let halves = [Span(start: span.start, end: middle), Span(start: middle, end: span.end)].map {
      sideways
        ? FractionalRect(columns: $0, rows: zone.bounds.rows)
        : FractionalRect(columns: zone.bounds.columns, rows: $0)
    }
    var zones = zones
    zones[index] = zone.with(bounds: halves[0])
    zones.insert(Zone(bounds: halves[1]), at: index + 1)
    return replacingZones(zones)
  }

  /// The zone that shares the whole of an edge, so that the two make one rectangle. Of several, the
  /// one with the lowest number.
  public func neighbour(of id: ZoneID, toward edge: ZoneEdges) -> Zone? {
    guard let zone = zones.first(where: { $0.id == id }) else { return nil }
    return zones.first { $0.id != id && $0.bounds.continues(zone.bounds, toward: edge) }
  }

  /// Makes one zone of a zone and its neighbour, under the zone's id and the lower of their numbers.
  public func joiningZone(_ id: ZoneID, toward edge: ZoneEdges) -> Layout? {
    guard let zone = zones.first(where: { $0.id == id }),
      let other = neighbour(of: id, toward: edge),
      let place = zones.firstIndex(where: { $0.id == id || $0.id == other.id })
    else { return nil }
    let joined = Zone(
      id: id, name: zone.name ?? other.name, bounds: zone.bounds.union(other.bounds))
    var rest = zones.filter { $0.id != id && $0.id != other.id }
    rest.insert(joined, at: place)
    return replacingZones(rest)
  }
}

extension FractionalRect {
  /// Whether this lies just past an edge of another rectangle, as long as that edge.
  fileprivate func continues(_ other: FractionalRect, toward edge: ZoneEdges) -> Bool {
    let touching: (Double, Double) -> Bool = { abs($0 - $1) < Span.tolerance }
    return switch edge {
    case .left: rows.isClose(to: other.rows) && touching(columns.end, other.columns.start)
    case .right: rows.isClose(to: other.rows) && touching(columns.start, other.columns.end)
    case .top: columns.isClose(to: other.columns) && touching(rows.end, other.rows.start)
    case .bottom: columns.isClose(to: other.columns) && touching(rows.start, other.rows.end)
    default: false
    }
  }

  fileprivate func union(_ other: FractionalRect) -> FractionalRect {
    FractionalRect(columns: columns.union(other.columns), rows: rows.union(other.rows))
  }
}

extension Span {
  fileprivate func union(_ other: Span) -> Span {
    Span(start: min(start, other.start), end: max(end, other.end))
  }
}
