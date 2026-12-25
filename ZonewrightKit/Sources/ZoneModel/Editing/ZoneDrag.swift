import Foundation

/// One press of the pointer on a canvas, from start to release. It keeps only where the one zone it
/// drags or draws is to go, so that whatever else changes meanwhile stays changed.
public struct ZoneDrag: Sendable {
  /// How near the pointer must be to an edge to hold it, in points of the canvas.
  public static let grabReach = 6.0
  /// How near an edge is drawn to another, in points of the canvas.
  private static let snapReach = 7.0
  /// A pointer that moves less than this clicks without changing anything.
  private static let slack = 3.0

  public let start: ScreenPoint
  /// Nil when it began on empty space, where a drag draws a zone.
  public let grab: ZoneGrab?
  public private(set) var isCancelled = false
  private let canvas: ScreenRect
  private let base: Layout
  private let drawnID = ZoneID()
  /// Nil until the pointer has moved, and once the drag is cancelled.
  private var bounds: FractionalRect?

  public init(
    at start: ScreenPoint, on canvas: ScreenRect, of layout: Layout, selected: ZoneID?
  ) {
    self.start = start
    self.canvas = canvas
    base = layout
    grab = layout.grab(at: start, on: canvas, selected: selected, reach: Self.grabReach)
  }

  /// The zone it holds, or the one it has started to draw.
  public var zone: ZoneID? { grab?.zone ?? (bounds == nil ? nil : drawnID) }

  public mutating func move(to location: ScreenPoint, rules: EditRules) {
    let distance = hypot(location.x - start.x, location.y - start.y)
    guard !isCancelled, bounds != nil || distance >= Self.slack else { return }
    bounds = destination(for: location, rules: rules)
  }

  /// Puts the zones back as they were before the drag. The rest of the drag does nothing.
  public mutating func cancel() {
    isCancelled = true
    bounds = nil
  }

  /// The layout with what the drag has done so far. A zone deleted meanwhile stays deleted, and a
  /// layout other than the one the drag began on is left alone.
  public func applied(to layout: Layout) -> Layout {
    guard layout.id == base.id, let bounds else { return layout }
    guard let grab else { return layout.adding(Zone(id: drawnID, bounds: bounds)) }
    return layout.changingZone(grab.zone) { $0.with(bounds: bounds) }
  }

  private func destination(for location: ScreenPoint, rules: EditRules) -> FractionalRect? {
    var rules = rules
    rules.reach = FractionalSize(
      width: Self.snapReach / canvas.width, height: Self.snapReach / canvas.height)
    guard let grab else {
      return base.drawnBounds(from: fraction(of: start), to: fraction(of: location), rules: rules)
    }
    let offset = FractionalOffset(
      x: (location.x - start.x) / canvas.width, y: (location.y - start.y) / canvas.height)
    let dragged =
      grab.edges.isEmpty
      ? base.movingZone(grab.zone, by: offset, rules: rules)
      : base.resizingZone(grab.zone, grab.edges, by: offset, rules: rules)
    return dragged.zones.first { $0.id == grab.zone }?.bounds
  }

  private func fraction(of point: ScreenPoint) -> FractionalPoint {
    FractionalPoint(
      x: (point.x - canvas.x) / canvas.width, y: (point.y - canvas.y) / canvas.height)
  }
}
