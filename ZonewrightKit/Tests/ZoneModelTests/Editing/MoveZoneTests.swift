import Testing
import ZoneModel

@Suite("Moving a zone")
struct MoveZoneTests {
  private func move(
    _ layout: ZoneModel.Layout, _ index: Int, _ x: Double, _ y: Double,
    rules: EditRules = EditRules()
  ) -> ZoneModel.Layout {
    layout.movingZone(layout.zones[index].id, by: FractionalOffset(x: x, y: y), rules: rules)
  }

  @Test("a moved zone keeps its size, its id and its number")
  func moves() throws {
    let layout = try sample((0, 0, 0.25, 0.5), (0.5, 0.5, 0.5, 0.5))

    let moved = move(layout, 0, 0.125, 0.25)

    #expect(try frames(moved) == [rect(125, 250, 250, 500), rect(500, 500, 500, 500)])
    #expect(moved.zones.map(\.id) == layout.zones.map(\.id))
    #expect(moved.id == layout.id)
  }

  @Test(
    "a zone moved past the display stops at its edge, with its size",
    arguments: [(-0.9, -0.9, 0.0, 0.0), (0.9, 0.9, 750.0, 500.0)])
  func staysOnTheDisplay(x: Double, y: Double, left: Double, top: Double) throws {
    let layout = try sample((0.25, 0.25, 0.25, 0.5))

    let moved = move(layout, 0, x, y)

    #expect(try frames(moved) == [rect(left, top, 250, 500)])
  }

  @Test("with snap to grid, the side nearer a grid line lands on it")
  func nearerSideSnaps() throws {
    let quarters = EditRules(grid: SnapGrid(columns: 4, rows: 4))
    let layout = try sample((0, 0, 0.3, 0.3))

    // The left side would be at 0.23, 0.02 from a line, and the right at 0.53, 0.03 from one.
    let byLeft = move(layout, 0, 0.23, 0, rules: quarters)
    // The left side would be at 0.19, 0.06 from a line, and the right at 0.49, 0.01 from one.
    let byRight = move(layout, 0, 0.19, 0, rules: quarters)

    #expect(try frames(byLeft) == [rect(250, 0, 300, 300)])
    #expect(try frames(byRight) == [rect(200, 0, 300, 300)])
  }

  @Test(
    "a zone moved against a neighbour shares its edge exactly on displays of any width",
    arguments: [1000.0, 1366, 1440, 2560, 3440, 5120])
  func sharesAnEdge(width: Double) throws {
    let near = EditRules(reach: FractionalSize(width: 0.02, height: 0.02))
    let sevenths = 1.0 / 7
    let layout = try sample((3 * sevenths, 0, sevenths, 1), (0, 0, 2 * sevenths, 1))

    let fromRight = move(layout, 1, 0.58, 0, rules: near)
    let fromLeft = move(layout, 1, 0.15, 0, rules: near)

    let after = try frames(fromRight, width, 1000)
    #expect(after[0].x + after[0].width == after[1].x)
    let before = try frames(fromLeft, width, 1000)
    #expect(before[1].x + before[1].width == before[0].x)
  }

  @Test("a zone moved straight down does not slide sideways to the grid")
  func untouchedAxis() throws {
    let quarters = EditRules(grid: SnapGrid(columns: 4, rows: 4))
    let layout = try sample((0.1, 0, 0.3, 0.25))

    let moved = move(layout, 0, 0, 0.27, rules: quarters)

    #expect(try frames(moved) == [rect(100, 250, 300, 250)])
  }

  @Test("moving a zone that is not there changes nothing")
  func missingZone() throws {
    let layout = try sample((0, 0, 0.5, 0.5))

    let moved = layout.movingZone(
      ZoneID(), by: FractionalOffset(x: 0.5, y: 0.5), rules: EditRules())

    #expect(moved == layout)
  }
}
