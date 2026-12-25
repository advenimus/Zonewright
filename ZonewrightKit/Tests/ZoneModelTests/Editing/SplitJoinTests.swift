import Testing
import ZoneModel

@Suite("Splitting, joining and placing zones")
struct SplitJoinTests {
  @Test("a split left and right halves the zone, numbers the new half next and keeps the old id")
  func splitsSideways() throws {
    let layout = try sample((0, 0, 0.5, 1), (0.5, 0, 0.5, 1))

    let split = try #require(
      layout.splittingZone(layout.zones[0].id, .leftAndRight, rules: .init()))

    #expect(
      try frames(split) == [
        rect(0, 0, 250, 1000), rect(250, 0, 250, 1000), rect(500, 0, 500, 1000),
      ])
    #expect(split.zones[0].id == layout.zones[0].id)
    #expect(split.zones[2] == layout.zones[1])
  }

  @Test("a split top and bottom halves the zone, sharing an edge on a display of odd height")
  func splitsDownward() throws {
    let layout = try sample((0.25, 0, 0.5, 1))

    let split = try #require(
      layout.splittingZone(layout.zones[0].id, .topAndBottom, rules: .init()))

    #expect(try frames(split, 1000, 1001) == [rect(250, 0, 500, 501), rect(250, 501, 500, 500)])
  }

  @Test("a zone too thin for two halves of the smallest size cannot be split that way")
  func refusesAThinSplit() throws {
    let rules = EditRules(minimum: FractionalSize(width: 0.1, height: 0.1))
    let layout = try sample((0, 0, 0.19, 0.2))

    #expect(layout.splittingZone(layout.zones[0].id, .leftAndRight, rules: rules) == nil)
    #expect(layout.splittingZone(layout.zones[0].id, .topAndBottom, rules: rules) != nil)
    #expect(layout.splittingZone(ZoneID(), .topAndBottom, rules: rules) == nil)
  }

  @Test("splitting and joining again gives back the zone, three levels deep")
  func splitThenJoin() throws {
    let layout = try sample((0.0, 0, 1.0 / 3, 1))
    let id = layout.zones[0].id
    var split = layout
    for axis in [SplitAxis.leftAndRight, .topAndBottom, .leftAndRight] {
      split = try #require(split.splittingZone(id, axis, rules: .init()))
    }
    for edge in [ZoneEdges.right, .bottom, .right] {
      split = try #require(split.joiningZone(id, toward: edge))
    }

    #expect(split.zones.map(\.id) == [id])
    #expect(try frames(split, 1366, 768) == frames(layout, 1366, 768))
  }

  @Test(
    "two zones that share a whole edge join into one, from either side",
    arguments: [(0, ZoneEdges.right), (1, ZoneEdges.left)])
  func joins(index: Int, edge: ZoneEdges) throws {
    var layout = try sample((0, 0, 1.0 / 3, 1), (1.0 / 3, 0, 1.0 / 3, 1), (2.0 / 3, 0, 1.0 / 3, 1))
    layout = layout.renamingZone(layout.zones[1].id, to: "Middle")
    let id = layout.zones[index].id

    let joined = try #require(layout.joiningZone(id, toward: edge))

    #expect(try frames(joined) == [rect(0, 0, 667, 1000), rect(667, 0, 333, 1000)])
    #expect(joined.zones[0].id == id)
    #expect(joined.zones[0].name == "Middle")
  }

  @Test("zones stacked on one another join upward and downward")
  func joinsStacked() throws {
    let layout = try sample((0, 0, 0.5, 0.25), (0, 0.25, 0.5, 0.75))

    let up = try #require(layout.joiningZone(layout.zones[1].id, toward: .top))
    let down = try #require(layout.joiningZone(layout.zones[0].id, toward: .bottom))

    #expect(try frames(up) == [rect(0, 0, 500, 1000)])
    #expect(try frames(down) == [rect(0, 0, 500, 1000)])
    #expect(up.zones[0].id == layout.zones[1].id)
  }

  @Test(
    "zones that share only part of an edge, or none, cannot be joined",
    arguments: [ZoneEdges.left, .right, .top, .bottom],
    // Placed to the right of a zone that fills the left half. The other sides mirror them.
    [(0.5, 0.0, 0.5, 0.5), (0.5, 0.25, 0.5, 0.75), (0.6, 0.0, 0.4, 1.0), (0.4, 0.0, 0.6, 1.0)])
  func refusesToJoin(edge: ZoneEdges, other: (Double, Double, Double, Double)) throws {
    let turned = { (rect: (Double, Double, Double, Double)) in
      let (x, y, width, height) = rect
      return switch edge {
      case .left: (1 - x - width, y, width, height)
      case .top: (y, 1 - x - width, height, width)
      case .bottom: (y, x, height, width)
      default: rect
      }
    }
    let layout = try sample(turned((0, 0, 0.5, 1)), turned(other))

    #expect(layout.joiningZone(layout.zones[0].id, toward: edge) == nil)
    #expect(layout.neighbour(of: layout.zones[0].id, toward: edge) == nil)
  }

  @Test("a zone exactly twice the smallest size splits, whatever rounding its fractions carry")
  func splitsAtTwiceTheSmallestSize() throws {
    let rules = EditRules(minimum: FractionalSize(width: 0.1, height: 0.1))
    // 0.3 - 0.1 is a hair under 0.2.
    let layout = try sample((0.1, 0.1, 0.3 - 0.1, 0.3 - 0.1))
    let id = layout.zones[0].id

    let sideways = try #require(layout.splittingZone(id, .leftAndRight, rules: rules))
    let downward = try #require(layout.splittingZone(id, .topAndBottom, rules: rules))

    #expect(try frames(sideways) == [rect(100, 100, 100, 200), rect(200, 100, 100, 200)])
    #expect(try frames(downward) == [rect(100, 100, 200, 100), rect(100, 200, 200, 100)])
  }

  @Test(
    "a preset position sets the selected zone's rectangle",
    arguments: [
      (ZonePosition.full, 0.0, 0.0, 1200.0, 900.0), (.leftHalf, 0, 0, 600, 900),
      (.rightHalf, 600, 0, 600, 900), (.topHalf, 0, 0, 1200, 450),
      (.bottomHalf, 0, 450, 1200, 450), (.leftThird, 0, 0, 400, 900),
      (.middleThird, 400, 0, 400, 900), (.rightThird, 800, 0, 400, 900),
      (.leftTwoThirds, 0, 0, 800, 900), (.rightTwoThirds, 400, 0, 800, 900),
      (.topLeftQuarter, 0, 0, 600, 450), (.topRightQuarter, 600, 0, 600, 450),
      (.bottomLeftQuarter, 0, 450, 600, 450), (.bottomRightQuarter, 600, 450, 600, 450),
      (.middle, 300, 225, 600, 450),
    ])
  func places(position: ZonePosition, x: Double, y: Double, width: Double, height: Double) throws {
    let layout = try sample((0.1, 0.1, 0.2, 0.2))

    let placed = layout.placingZone(layout.zones[0].id, at: position)

    #expect(try frames(placed, 1200, 900) == [rect(x, y, width, height)])
    #expect(placed.zones[0].id == layout.zones[0].id)
  }

  @Test("every preset position is covered above")
  func allPositions() {
    #expect(ZonePosition.allCases.count == 15)
  }
}
