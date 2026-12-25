import Testing
import ZoneModel

@Suite("Taking hold of a zone on the canvas")
struct ZoneGrabTests {
  /// What a press takes hold of, on a canvas 1000 wide and 200 high with 6 points of reach.
  private func grab(
    _ layout: ZoneModel.Layout, _ x: Double, _ y: Double, selected: Int? = nil
  ) throws -> (zone: Int, edges: ZoneEdges)? {
    let canvas = try rect(100, 50, 1000, 200)
    let grab = layout.grab(
      at: ScreenPoint(x: 100 + x, y: 50 + y), on: canvas,
      selected: selected.map { layout.zones[$0].id }, reach: 6)
    return grab.flatMap { grab in
      layout.zones.firstIndex { $0.id == grab.zone }.map { ($0, grab.edges) }
    }
  }

  private func expect(
    _ layout: ZoneModel.Layout, _ x: Double, _ y: Double, selected: Int? = nil, takes zone: Int?,
    _ edges: ZoneEdges = [], sourceLocation: SourceLocation = #_sourceLocation
  ) throws {
    let found = try grab(layout, x, y, selected: selected)
    #expect(found?.zone == zone, sourceLocation: sourceLocation)
    if zone != nil { #expect(found?.edges == edges, sourceLocation: sourceLocation) }
  }

  @Test("the middle of a zone moves it, and its edges and corners resize it")
  func edgesAndCorners() throws {
    // 200 to 600 across and 50 to 150 down the canvas.
    let layout = try sample((0.2, 0.25, 0.4, 0.5))

    try expect(layout, 400, 100, takes: 0)
    try expect(layout, 203, 100, takes: 0, .left)
    try expect(layout, 596, 100, takes: 0, .right)
    try expect(layout, 400, 52, takes: 0, .top)
    try expect(layout, 400, 147, takes: 0, .bottom)
    try expect(layout, 203, 52, takes: 0, [.left, .top])
    try expect(layout, 597, 147, takes: 0, [.right, .bottom])
    try expect(layout, 100, 100, takes: nil)
  }

  @Test("just outside an edge takes hold of it only on the selected zone")
  func outsideTheSelected() throws {
    let layout = try sample((0, 0, 0.5, 1), (0.5, 0, 0.5, 1))

    try expect(layout, 504, 100, takes: 1, .left)
    try expect(layout, 504, 100, selected: 0, takes: 0, .right)
    try expect(layout, 520, 100, selected: 0, takes: 1)
    try expect(layout, -4, 100, takes: nil)
    try expect(layout, -4, 100, selected: 0, takes: 0, .left)
  }

  @Test("of overlapping zones the smallest is taken, also while a larger one is selected")
  func overlapping() throws {
    let layout = try sample((0, 0, 1, 1), (0.25, 0.25, 0.5, 0.5))

    try expect(layout, 500, 100, takes: 1)
    try expect(layout, 100, 100, takes: 0)
    try expect(layout, 500, 100, selected: 0, takes: 1)
    try expect(layout, 100, 100, selected: 0, takes: 0)
  }

  @Test("the selected zone's edges stay in reach where a smaller zone lies on them")
  func selectedEdges() throws {
    // The smaller zone is flush with the left side of the display.
    let layout = try sample((0, 0, 1, 1), (0, 0.25, 0.5, 0.5))

    try expect(layout, 3, 100, takes: 1, .left)
    try expect(layout, 3, 100, selected: 0, takes: 0, .left)
    try expect(layout, 20, 100, selected: 0, takes: 1)
  }

  @Test("of two zones of the same size, the selected one is taken")
  func sameSize() throws {
    let layout = try sample((0.25, 0.25, 0.5, 0.5), (0.25, 0.25, 0.5, 0.5))

    try expect(layout, 500, 100, selected: 0, takes: 0)
    try expect(layout, 500, 100, selected: 1, takes: 1)
  }

  @Test("a zone only 4 points wide can still be moved, and resized from beside it")
  func veryThin() throws {
    let layout = try sample((0, 0, 0.5, 1), (0.5, 0, 0.004, 1), (0.504, 0, 0.496, 1))

    try expect(layout, 502, 100, takes: 1)
    try expect(layout, 497, 100, takes: 1, .left)
    try expect(layout, 506, 100, takes: 1, .right)
    try expect(layout, 502, 100, selected: 1, takes: 1)
    try expect(layout, 496, 100, selected: 1, takes: 1, .left)
    try expect(layout, 508, 100, selected: 1, takes: 1, .right)
    try expect(layout, 480, 100, takes: 0)
  }
}
