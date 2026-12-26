import Foundation

private let duplicateOffset = 0.04
private let newZoneStep = 0.05
private let newZoneStart = 0.25

extension Layout {
  /// The rectangle of a zone drawn from one corner to the other. Both corners snap, and a zone drawn
  /// smaller than the smallest size grows from where the drawing started.
  public func drawnBounds(
    from start: FractionalPoint, to end: FractionalPoint, rules: EditRules
  ) -> FractionalRect {
    let guides = guides(for: nil, rules: rules)
    let columns = Span(
      drawnFrom: start.x, to: end.x, minimum: rules.minimum.width, guides: guides.columns)
    let rows = Span(
      drawnFrom: start.y, to: end.y, minimum: rules.minimum.height, guides: guides.rows)
    return FractionalRect(columns: columns, rows: rows)
  }

  /// A quarter of the display in its middle, set aside from any zone that is already just there.
  public func newZoneBounds() -> FractionalRect {
    let size = 1 - 2 * newZoneStart
    let starts = stride(from: newZoneStart, through: 1 - size, by: newZoneStep)
    let places = starts.map { start in
      FractionalRect(
        columns: Span(start: start, end: start + size),
        rows: Span(start: start, end: start + size))
    }
    return places.first { place in !zones.contains { $0.bounds.isClose(to: place) } } ?? places[0]
  }

  /// Gives the zone the last number. A zone that is there already is not added again.
  public func adding(_ zone: Zone) -> Layout {
    guard !zones.contains(where: { $0.id == zone.id }) else { return self }
    return replacingZones(zones + [zone])
  }

  public func removingZone(_ id: ZoneID) -> Layout {
    replacingZones(zones.filter { $0.id != id })
  }

  /// The same zone under an id of its own, a little down and right, or up and left where there is no
  /// room, or else a little smaller. Nil when there is no such zone.
  public func copy(ofZone id: ZoneID) -> Zone? {
    zones.first { $0.id == id }.map { zone in
      var bounds = FractionalRect(
        columns: zone.bounds.columns.setAside(by: duplicateOffset),
        rows: zone.bounds.rows.setAside(by: duplicateOffset))
      if bounds.isClose(to: zone.bounds) {
        bounds = FractionalRect(
          columns: zone.bounds.columns.trimmed(by: duplicateOffset),
          rows: zone.bounds.rows.trimmed(by: duplicateOffset))
      }
      return Zone(name: zone.name, bounds: bounds)
    }
  }

  /// A name that shows nothing takes the name away.
  public func renamingZone(_ id: ZoneID, to name: String) -> Layout {
    let name = name.asName
    return changingZone(id) { zone in
      Zone(id: zone.id, name: name.isEmpty ? nil : name, bounds: zone.bounds)
    }
  }

  /// Moves a zone to a place in the order. A number outside the list means its start or end.
  public func renumberingZone(_ id: ZoneID, to number: Int) -> Layout {
    guard let zone = zones.first(where: { $0.id == id }) else { return self }
    var others = zones.filter { $0.id != id }
    others.insert(zone, at: min(max(number, 1) - 1, others.count))
    return replacingZones(others)
  }
}

extension Span {
  fileprivate init(drawnFrom start: Double, to end: Double, minimum: Double, guides: Guides) {
    let from = guides.snapped(start).held(between: 0, and: 1)
    let to = guides.snapped(end).held(between: 0, and: 1)
    let length = max(abs(to - from), min(minimum, 1))
    // Growing goes the way the pointer went.
    let lowest = (end < start ? from - length : from).held(between: 0, and: 1 - length)
    self.init(start: abs(to - from) < length ? lowest : min(from, to), end: 0)
    self.end = self.start + length
  }

  fileprivate func setAside(by offset: Double) -> Span {
    let moved = end + offset <= 1 ? start + offset : (start - offset).held(between: 0, and: 1)
    return Span(start: moved, end: min(moved + length, 1))
  }

  fileprivate func trimmed(by amount: Double) -> Span {
    Span(start: start + amount, end: end)
  }
}
