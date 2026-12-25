/// A zone and where it is on the display.
struct PlacedZone: Hashable, Sendable {
  let zone: Zone
  let frame: ScreenRect
}

/// The zones a window is in, and the rectangle around them.
struct OccupiedZones: Hashable, Sendable {
  let zones: [Zone]
  let frame: ScreenRect
}

extension ZonedArea {
  /// How far each side of a window may be off its zone. Some apps only take whole lines of text.
  static let slack = 24.0

  /// In the order of their numbers.
  var placedZones: [PlacedZone] {
    zones.map { PlacedZone(zone: $0, frame: area.frame(of: $0)) }
  }

  /// The zones a window with this frame is in: the one it fills, or all those it covers. An app may
  /// keep its window larger than its zone, so what it covers only in part does not count.
  ///
  /// Nil when it is in none.
  func zones(under window: ScreenRect) -> OccupiedZones? {
    let covered = zonesCovered(by: window)
    if let filled = covered.first(where: { $0.frame.isFilled(by: window) }) {
      return OccupiedZones(zones: [filled.zone], frame: filled.frame)
    }
    return ScreenRect(around: covered.map(\.frame)).map {
      OccupiedZones(zones: covered.map(\.zone), frame: $0)
    }
  }

  /// The zones a window with this frame is in. Empty when it is in none.
  public func zones(holding window: ScreenRect) -> [ZoneID] {
    zones(under: window)?.zones.map(\.id) ?? []
  }

  /// The zones that exactly make up a frame a command chose. Empty when it is no whole zones, as for a
  /// half of the display.
  public func zones(making frame: ScreenRect) -> [ZoneID] {
    if let zone = placedZones.first(where: { $0.frame.matches(frame) }) { return [zone.zone.id] }
    let within = placedZones.filter { frame.covers($0.frame, within: 1) }
    guard ScreenRect(around: within.map(\.frame))?.matches(frame) == true else { return [] }
    return within.map(\.zone.id)
  }

  /// The rectangle around these zones as they are now, or nil when they are not all here.
  public func frame(around ids: [ZoneID]) -> ScreenRect? {
    let found = placedZones.filter { ids.contains($0.zone.id) }
    return found.count == ids.count ? ScreenRect(around: found.map(\.frame)) : nil
  }

  func zonesCovered(by frame: ScreenRect) -> [PlacedZone] {
    placedZones.filter { frame.covers($0.frame, within: Self.slack) }
  }
}

extension ScreenRect {
  /// Whether this covers another rectangle, but for a strip of up to `slack` along each side.
  func covers(_ other: ScreenRect, within slack: Double) -> Bool {
    x <= other.x + slack && y <= other.y + slack && right >= other.right - slack
      && bottom >= other.bottom - slack
  }

  /// Whether a window with another frame counts as filling this one.
  func isFilled(by window: ScreenRect) -> Bool {
    window.covers(self, within: ZonedArea.slack) && covers(window, within: ZonedArea.slack)
  }
}
