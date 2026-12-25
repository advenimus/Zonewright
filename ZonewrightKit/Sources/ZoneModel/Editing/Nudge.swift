/// One press of an arrow key on a zone.
public struct Nudge: Hashable, Sendable {
  /// The edge the arrow points at.
  public let toward: ZoneEdges
  public let points: Double
  /// Whether it moves only the trailing edge: the right one sideways, and the bottom one up or down.
  public let resizes: Bool

  public init(toward: ZoneEdges, shift: Bool, command: Bool, option: Bool) {
    self.toward = toward
    points = command ? 10 : shift ? 5 : 1
    resizes = option
  }
}

extension Layout {
  /// Moves by points of a display with the given usable area. Nothing snaps.
  public func nudgingZone(
    _ id: ZoneID, _ nudge: Nudge, in area: ScreenRect, rules: EditRules
  ) -> Layout {
    let sideways = nudge.toward == .left || nudge.toward == .right
    let distance =
      (nudge.toward == .left || nudge.toward == .top ? -nudge.points : nudge.points)
      / (sideways ? area.width : area.height)
    let offset = FractionalOffset(x: sideways ? distance : 0, y: sideways ? 0 : distance)
    let free = rules.withoutSnapping
    guard nudge.resizes else { return movingZone(id, by: offset, rules: free) }
    return resizingZone(id, sideways ? .right : .bottom, by: offset, rules: free)
  }
}
