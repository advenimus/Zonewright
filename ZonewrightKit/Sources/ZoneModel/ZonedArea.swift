/// A display's usable area with the zones laid out on it.
public struct ZonedArea: Hashable, Sendable {
  public let zones: [Zone]
  public let area: SpacedArea
  public var usableArea: ScreenRect { area.usableArea }

  public init(zones: [Zone], usableArea: ScreenRect, spacing: Spacing = Spacing()) {
    self.zones = zones
    area = SpacedArea(usableArea, spacing: spacing)
  }

  /// Where a window belongs when it moves from this display to another: in the zone with the same
  /// number when it is in a zone here and the other display has that number, and otherwise in the
  /// same relative place at the same relative size.
  ///
  /// `zoneFrame` is what tells which zone the window is in: the frame it was last asked to take, or
  /// the one it has.
  public func frame(
    for window: ScreenRect, foundBy zoneFrame: ScreenRect, movingTo destination: ZonedArea
  ) -> ScreenRect {
    if let index = zones.firstIndex(where: { area.frame(of: $0).matches(zoneFrame) }),
      destination.zones.indices.contains(index)
    {
      return destination.area.frame(of: destination.zones[index])
    }
    return area.carry(window, to: destination.area)
  }
}
