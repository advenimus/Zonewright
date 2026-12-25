extension ZonedArea {
  /// The first zone by number that none of these windows covers.
  public func firstEmptyZone(besides windows: [ScreenRect]) -> Zone? {
    let taken = Set(windows.flatMap { zonesCovered(by: $0).map(\.zone.id) })
    return zones.first { !taken.contains($0.id) }
  }

  public func isInZone(_ window: ScreenRect) -> Bool {
    zones(under: window) != nil
  }

  /// Where windows go when the layout is filled with them, one frame for each in the order given.
  /// Each takes the nearest zone that is still empty. Those left over go one to a zone, from the last
  /// one back and round again. Empty when there are no zones.
  public func framesToFill(_ windows: [ScreenRect]) -> [ScreenRect] {
    let all = placedZones
    guard !all.isEmpty else { return [] }
    var empty = all
    var leftOver = 0
    return windows.map { window in
      if let zone = empty.nearest(to: window) {
        empty.removeAll { $0 == zone }
        return zone.frame
      }
      defer { leftOver += 1 }
      return all[all.count - 1 - leftOver % all.count].frame
    }
  }
}
