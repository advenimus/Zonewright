import Testing
import ZoneModel

@Suite("Resizing a zone")
struct ResizeZoneTests {
  private let quarters = EditRules(grid: SnapGrid(columns: 4, rows: 4))

  @Test("with snap to grid, the dragged edge lands on the nearest grid line")
  func landsOnTheGridLine() throws {
    let layout = try sample((0, 0, 0.3, 1))

    let resized = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.18, y: 0), rules: quarters)

    #expect(try frames(resized) == [rect(0, 0, 500, 1000)])
  }

  @Test("a corner drags two edges, and the other two stay where they are, off the grid too")
  func corner() throws {
    let layout = try sample((0.1, 0.1, 0.4, 0.4))

    let resized = layout.resizingZone(
      layout.zones[0].id, [.left, .top], by: FractionalOffset(x: 0.11, y: 0.2), rules: quarters)

    #expect(try frames(resized) == [rect(250, 250, 250, 250)])
  }

  @Test("an axis the pointer did not move along does not jump to the grid")
  func untouchedAxis() throws {
    let layout = try sample((0.1, 0.1, 0.4, 0.4))

    let resized = layout.resizingZone(
      layout.zones[0].id, [.right, .bottom], by: FractionalOffset(x: 0.24, y: 0), rules: quarters)

    #expect(try frames(resized) == [rect(100, 100, 650, 400)])
  }

  @Test("an edge stops at the edge of the display")
  func staysOnTheDisplay() throws {
    let layout = try sample((0.25, 0.25, 0.5, 0.5))

    let resized = layout.resizingZone(
      layout.zones[0].id, [.left, .bottom], by: FractionalOffset(x: -0.9, y: 0.9),
      rules: EditRules())

    #expect(try frames(resized) == [rect(0, 250, 750, 750)])
  }

  @Test("an edge stops where the zone would be smaller than the smallest size")
  func keepsTheSmallestSize() throws {
    let layout = try sample((0.25, 0.25, 0.5, 0.5))
    let rules = EditRules(minimum: FractionalSize(width: 0.125, height: 0.25))

    let inward = layout.resizingZone(
      layout.zones[0].id, [.left, .top], by: FractionalOffset(x: 0.9, y: 0.9), rules: rules)
    let other = layout.resizingZone(
      layout.zones[0].id, [.right, .bottom], by: FractionalOffset(x: -0.9, y: -0.9), rules: rules)

    #expect(try frames(inward) == [rect(625, 500, 125, 250)])
    #expect(try frames(other) == [rect(250, 250, 125, 250)])
  }

  @Test("a zone already thinner than the smallest size keeps its width rather than growing")
  func leavesAThinZoneThin() throws {
    let layout = try sample((0.25, 0.25, 0.01, 0.5))
    let rules = EditRules(minimum: FractionalSize(width: 0.125, height: 0.25))

    let resized = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: -0.5, y: 0), rules: rules)

    #expect(try frames(resized) == [rect(250, 250, 10, 500)])
  }

  @Test("a grid that does not divide the display evenly leaves no gap between neighbours")
  func unevenGrid() throws {
    let sevenths = EditRules(grid: SnapGrid(columns: 7, rows: 3))
    let layout = try sample((0, 0, 0.2, 1), (0.5, 0, 0.5, 1))

    let left = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.23, y: 0), rules: sevenths)
    let both = left.resizingZone(
      layout.zones[1].id, .left, by: FractionalOffset(x: -0.07, y: 0), rules: sevenths)

    // Three sevenths of 1000 is 428.57.
    #expect(try frames(both) == [rect(0, 0, 429, 1000), rect(429, 0, 571, 1000)])
  }
}
