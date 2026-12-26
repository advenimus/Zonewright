import Testing
import ZoneModel

/// The same numbers on every run.
private struct Sequence: RandomNumberGenerator {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var mixed = state
    mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
    mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
    return mixed ^ (mixed >> 31)
  }
}

@Suite("Editing held to its limits")
struct EditingLimitsTests {
  @Test(
    "zones drawn line to line on an uneven grid tile the display with no gap and no overlap",
    arguments: [3, 6, 7, 11, 13, 17], [997.0, 1366, 1440, 3440, 5120])
  func tiles(columns: Int, width: Double) throws {
    let rules = EditRules(grid: SnapGrid(columns: columns, rows: 1))
    var layout = try sample()
    for column in 0..<columns {
      // A little off each line, as a hand is.
      let from = (Double(column) + 0.2) / Double(columns)
      let to = (Double(column) + 0.9) / Double(columns)
      let bounds = layout.drawnBounds(
        from: FractionalPoint(x: from, y: 0), to: FractionalPoint(x: to, y: 1), rules: rules)
      layout = layout.adding(Zone(bounds: bounds))
    }

    let tiles = try frames(layout, width, 900)

    #expect(tiles.first?.x == 0)
    #expect(tiles.last.map { $0.x + $0.width } == width)
    #expect(zip(tiles, tiles.dropFirst()).allSatisfy { $0.x + $0.width == $1.x })
  }

  @Test("a zone at the smallest imported size can move all the way to the far edge")
  func movesThinZone() throws {
    let layout = try sample((0.5, 0.5, 1e-9, 1e-9))
    let resized = layout.resizingZone(
      layout.zones[0].id, .bottom, by: FractionalOffset(x: 0, y: 0.1), rules: EditRules())
    #expect(resized.zones[0].bounds.width == 1e-9)
    #expect(resized.zones[0].bounds.height > 0.1)
    let moved = layout.movingZone(
      layout.zones[0].id, by: FractionalOffset(x: 1, y: 1), rules: EditRules())
    let bounds = moved.zones[0].bounds

    #expect(bounds.x + bounds.width == 1)
    #expect(bounds.y + bounds.height == 1)
    #expect(bounds.width >= 1e-9)
    #expect(bounds.height >= 1e-9)
    #expect(
      try LayoutFile.layouts(in: LayoutFile.data(for: [moved])).first?.zones.first?.bounds == bounds
    )
  }

  @Test("with no smallest size asked for, a zone still cannot be dragged away to nothing")
  func neverEmpty() throws {
    let rules = EditRules(minimum: FractionalSize(width: 0, height: -1))
    let layout = try sample((0.25, 0.25, 0.5, 0.5))

    let resized = layout.resizingZone(
      layout.zones[0].id, [.right, .bottom], by: FractionalOffset(x: -1, y: -1), rules: rules)

    #expect(resized.zones[0].bounds.width > 0)
    #expect(resized.zones[0].bounds.height > 0)
  }

  @Test("thousands of edits in any order leave every zone on the display", arguments: [1, 2, 3, 4])
  func survivesAnyOrder(seed: UInt64) throws {
    var random = Sequence(state: seed)
    let area = try rect(0, 0, 3440, 1440)
    let rules = EditRules(
      minimum: FractionalSize(width: 0.01, height: 0.03), grid: SnapGrid(columns: 7, rows: 3),
      reach: FractionalSize(width: 0.005, height: 0.01))
    let edges: [ZoneEdges] = [.left, .right, .top, .bottom, [.left, .top], [.right, .bottom]]
    var layout = try sample((0, 0, 1.0 / 3, 1), (1.0 / 3, 0, 2.0 / 3, 1))

    for step in 1...4000 {
      let id = layout.zones.randomElement(using: &random)?.id ?? ZoneID()
      let offset = FractionalOffset(
        x: Double.random(in: -0.6...0.6, using: &random),
        y: Double.random(in: -0.6...0.6, using: &random))
      let edge = edges.randomElement(using: &random) ?? .left
      let arrow = edges.prefix(4).randomElement(using: &random) ?? .left
      let nudge = Nudge(toward: arrow, shift: .random(using: &random), command: false, option: true)
      switch Int.random(in: 0..<8, using: &random) {
      case 0: layout = layout.movingZone(id, by: offset, rules: rules)
      case 1: layout = layout.resizingZone(id, edge, by: offset, rules: rules)
      case 2: layout = layout.nudgingZone(id, nudge, in: area, rules: rules)
      case 3: layout = layout.splittingZone(id, .leftAndRight, rules: rules) ?? layout
      case 4: layout = layout.splittingZone(id, .topAndBottom, rules: rules) ?? layout
      case 5: layout = layout.joiningZone(id, toward: arrow) ?? layout.removingZone(id)
      case 6: layout = layout.copy(ofZone: id).map(layout.adding) ?? layout
      default: layout = layout.adding(Zone(bounds: layout.newZoneBounds()))
      }

      let inside = layout.zones.allSatisfy { zone in
        let bounds = zone.bounds
        return bounds.x >= 0 && bounds.y >= 0 && bounds.x + bounds.width <= 1 + 1e-9
          && bounds.y + bounds.height <= 1 + 1e-9 && bounds.width >= 0.01 - 1e-6
          && bounds.height >= 0.03 - 1e-6
      }
      try #require(inside, "A zone broke its limits at step \(step) of seed \(seed)")
      try #require(Set(layout.zones.map(\.id)).count == layout.zones.count)
      if layout.zones.count > 20 { layout = layout.removingZone(layout.zones[0].id) }
    }
  }
}
