/// Two windows trading places, or one window moving into a zone that nobody is in.
public struct ZoneTrade: Hashable, Sendable {
  public struct Partner: Hashable, Sendable {
    /// Its place among the windows that were offered.
    public let index: Int
    public let destination: ScreenRect

    public init(index: Int, destination: ScreenRect) {
      self.index = index
      self.destination = destination
    }
  }

  public let destination: ScreenRect
  public let partner: Partner?
}

extension ZonedArea {
  /// A trade with the window in the neighbouring zone in a direction. `others` are listed front to
  /// back, and the first one in that zone takes part. A window in no zone goes to the nearest one.
  /// Nil when there is no zone further that way.
  public func trade(
    _ direction: Direction, from window: ScreenRect, with others: [ScreenRect]
  ) -> ZoneTrade? {
    guard let own = zones(under: window) else {
      return nearestZone(to: window).map { ZoneTrade(destination: $0, partner: nil) }
    }
    guard let next = zoneBeside(own, direction) else { return nil }
    for (index, other) in others.enumerated() {
      guard let theirs = zones(under: other), theirs.zones.contains(next.zone),
        !theirs.zones.contains(where: own.zones.contains)
      else { continue }
      return ZoneTrade(
        destination: theirs.frame, partner: .init(index: index, destination: own.frame))
    }
    return ZoneTrade(destination: next.frame, partner: nil)
  }

  /// Whether two windows are in the same zones, and in no other.
  public func areTogether(_ window: ScreenRect, _ other: ScreenRect) -> Bool {
    guard let zones = zones(under: window)?.zones else { return false }
    return zones == self.zones(under: other)?.zones
  }
}
