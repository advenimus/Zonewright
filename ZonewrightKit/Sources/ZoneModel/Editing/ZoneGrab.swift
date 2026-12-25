/// What a press on the canvas takes hold of.
public struct ZoneGrab: Hashable, Sendable {
  public let zone: ZoneID
  /// The edges a drag moves. Empty when it moves the whole zone.
  public let edges: ZoneEdges

  public init(zone: ZoneID, edges: ZoneEdges) {
    self.zone = zone
    self.edges = edges
  }
}

extension Layout {
  /// The zones from the back of a canvas to its front: a smaller zone lies on a larger one, and of
  /// two the same size the selected one is on top.
  public func stacked(selected: ZoneID?) -> [Zone] {
    let height = { (zone: Zone) in
      // Sizes that differ only by the error of adding fractions count as the same.
      let size = (zone.bounds.width * zone.bounds.height / Span.tolerance).rounded()
      return (-size, zone.id == selected ? 1 : 0)
    }
    return zones.sorted { height($0) < height($1) }
  }

  /// The zone and the part of it at a point on a canvas. `reach` is how near an edge counts as on
  /// it. The selected zone's edges come first, also from just outside them. Otherwise it is the zone
  /// on top there, which is the smallest, counting a very thin one as wide enough to hit.
  public func grab(
    at point: ScreenPoint, on canvas: ScreenRect, selected: ZoneID?, reach: Double
  ) -> ZoneGrab? {
    let smallestTarget = 2 * reach
    let touched = stacked(selected: selected).compactMap {
      zone -> (id: ZoneID, edges: ZoneEdges)? in
      let frame = zone.frame(in: canvas)
      let isSelected = zone.id == selected
      let target = frame.widened(
        by: isSelected ? reach : max(smallestTarget - frame.width, 0) / 2,
        and: isSelected ? reach : max(smallestTarget - frame.height, 0) / 2)
      return target.contains(point) ? (zone.id, frame.edges(at: point, reach: reach)) : nil
    }
    let handle = touched.first { $0.id == selected && !$0.edges.isEmpty }
    return (handle ?? touched.last).map { ZoneGrab(zone: $0.id, edges: $0.edges) }
  }
}

extension ScreenRect {
  fileprivate func widened(by sideways: Double, and upward: Double) -> ScreenRect {
    ScreenRect(
      left: x - sideways, top: y - upward, width: width + 2 * sideways, height: height + 2 * upward)
  }

  /// Inside, an edge is only as wide as leaves a middle to move the zone by. A zone too thin for
  /// that has its edges outside.
  fileprivate func edges(at point: ScreenPoint, reach: Double) -> ZoneEdges {
    let inward = { (length: Double) in max(min(reach, (length - 2 * reach) / 2), 0) }
    var edges: ZoneEdges = []
    if point.x < x + inward(width) {
      edges.insert(.left)
    } else if point.x >= right - inward(width) {
      edges.insert(.right)
    }
    if point.y < y + inward(height) {
      edges.insert(.top)
    } else if point.y >= bottom - inward(height) {
      edges.insert(.bottom)
    }
    return edges
  }
}
