/// Where the zone actions take a window. Each is given the window's frame, or the frame it was asked
/// to take when its app changed that.
extension ZonedArea {
  /// The neighbouring zone in a direction, or the nearest zone for a window that is in none. Nil when
  /// there is no zone further that way.
  public func step(_ direction: Direction, from window: ScreenRect) -> ScreenRect? {
    guard let occupied = zones(under: window) else { return nearestZone(to: window) }
    return placedZones.nextTo(occupied.frame, direction)?.frame
  }

  /// The window's zones and the next one in a direction, as one rectangle, or the nearest zone for a
  /// window that is in none. Nil when there is no zone further that way.
  public func expand(_ direction: Direction, from window: ScreenRect) -> ScreenRect? {
    guard let occupied = zones(under: window) else { return nearestZone(to: window) }
    return zoneBeyond(occupied, direction).flatMap {
      ScreenRect(around: [occupied.frame, $0.frame])
    }
  }

  /// What is left of the window's zones without those that reach furthest in a direction. Nil when
  /// nothing would be left, or the window is in no zone.
  public func shrink(_ direction: Direction, from window: ScreenRect) -> ScreenRect? {
    guard let whole = zones(under: window)?.frame else { return nil }
    let parts = zonesCovered(by: whole).filter { !$0.frame.isFilled(by: whole) }
    // One large zone with a small one in it is not made up of zones that could be given up.
    guard let together = ScreenRect(around: parts.map(\.frame)), together.isFilled(by: whole)
    else { return nil }
    let kept = parts.filter { $0.frame.reach(direction) < whole.reach(direction) - Self.slack }
    return ScreenRect(around: kept.map(\.frame))
  }

  /// The place in `zones` of the neighbour of the zone at `index`. Nil when there is none that way.
  ///
  /// Zones with one centre lie in no direction from each other, so right and down go through them in
  /// number order, and left and up back, before leaving them.
  public func index(nextTo index: Int, _ direction: Direction) -> Int? {
    let placed = placedZones
    let stacked = placed.indices.filter {
      placed[$0].frame.sharesCenter(with: placed[index].frame)
    }
    let isForward = direction == .right || direction == .down
    if let next = isForward
      ? stacked.first(where: { $0 > index }) : stacked.last(where: { $0 < index })
    {
      return next
    }
    let next = placed.nextTo(placed[index].frame, direction)
    return next.flatMap { placed.firstIndex(of: $0) }
  }

  func nearestZone(to window: ScreenRect) -> ScreenRect? {
    placedZones.nearest(to: window)?.frame
  }

  /// The next zone the window is not over yet. One around the window comes last, as it takes in all
  /// the others that could be next.
  private func zoneBeyond(_ occupied: OccupiedZones, _ direction: Direction) -> PlacedZone? {
    let place = occupied.frame
    let isBeyond = { (zone: PlacedZone) in
      zone.frame.reach(direction) > place.reach(direction) + Self.slack
    }
    let around = placedZones.filter { $0.frame.covers(place, within: Self.slack) }
    return zonesApart(from: place).filter(isBeyond).nextTo(place, direction)
      ?? around.filter(isBeyond).nearest(to: place)
  }

  /// The next zone that has a place of its own, neither within the window's zones nor around them.
  func zoneBeside(_ occupied: OccupiedZones, _ direction: Direction) -> PlacedZone? {
    zonesApart(from: occupied.frame).nextTo(occupied.frame, direction)
  }

  private func zonesApart(from place: ScreenRect) -> [PlacedZone] {
    placedZones.filter {
      !$0.frame.covers(place, within: Self.slack) && !place.covers($0.frame, within: Self.slack)
    }
  }
}

extension [PlacedZone] {
  /// The one whose centre is nearest, and of equal ones the first.
  func nearest(to other: ScreenRect) -> PlacedZone? {
    self.min { other.distanceToCenter(of: $0.frame) < other.distanceToCenter(of: $1.frame) }
  }

  /// The one with the nearest centre in a direction. Zones beside the frame come first. One that is
  /// only diagonal counts when it lies further that way than across.
  fileprivate func nextTo(_ frame: ScreenRect, _ direction: Direction) -> PlacedZone? {
    let further = filter { frame.distance(direction, toCenterOf: $0.frame) >= leastCenterStep }
    let beside = further.filter { frame.isBeside($0.frame, along: direction) }
    let diagonal = further.filter {
      frame.distance(direction, toCenterOf: $0.frame) * 2.squareRoot()
        >= frame.distanceToCenter(of: $0.frame)
    }
    return (beside.isEmpty ? diagonal : beside).nearest(to: frame)
  }
}
