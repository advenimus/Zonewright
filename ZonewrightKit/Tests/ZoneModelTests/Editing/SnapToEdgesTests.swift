import Testing
import ZoneModel

@Suite("Snapping to the edges of zones and of the display")
struct SnapToEdgesTests {
  private let near = EditRules(reach: FractionalSize(width: 0.02, height: 0.02))

  @Test("a dragged edge close to another zone's edge lands on it, and the two share it exactly")
  func landsOnAnotherZone() throws {
    let third = 1.0 / 3
    let layout = try sample((0, 0, 0.2, 1), (third, 0, third, 1))

    let resized = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.12, y: 0), rules: near)

    #expect(try frames(resized) == [rect(0, 0, 333, 1000), rect(333, 0, 334, 1000)])
    #expect(try frames(resized, 3440, 1440)[0] == rect(0, 0, 1147, 1440))
    #expect(try frames(resized, 3440, 1440)[1] == rect(1147, 0, 1146, 1440))
  }

  @Test("an edge out of reach of the others stays where it was dragged")
  func leavesAFarEdge() throws {
    let layout = try sample((0, 0, 0.2, 1), (0.5, 0, 0.5, 1))

    let resized = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.25, y: 0), rules: near)

    #expect(try frames(resized)[0] == rect(0, 0, 450, 1000))
  }

  @Test("a dragged edge close to the display's edge lands on it")
  func landsOnTheDisplay() throws {
    let layout = try sample((0.1, 0.1, 0.5, 0.5))

    let resized = layout.resizingZone(
      layout.zones[0].id, [.left, .top], by: FractionalOffset(x: -0.09, y: -0.085), rules: near)

    #expect(try frames(resized) == [rect(0, 0, 600, 600)])
  }

  @Test("the nearer of a grid line and another zone's edge wins")
  func gridOrEdge() throws {
    let both = EditRules(
      grid: SnapGrid(columns: 4, rows: 4), reach: FractionalSize(width: 0.1, height: 0.1))
    let layout = try sample((0, 0, 0.1, 1), (0.33, 0.5, 0.2, 0.5))

    let toGrid = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.16, y: 0), rules: both)
    let toEdge = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.22, y: 0), rules: both)

    #expect(try frames(toGrid)[0] == rect(0, 0, 250, 1000))
    #expect(try frames(toEdge)[0] == rect(0, 0, 330, 1000))
  }

  @Test("a zone's edge wins over a grid line that is just as near")
  func edgeWinsATie() throws {
    let both = EditRules(
      grid: SnapGrid(columns: 4, rows: 4), reach: FractionalSize(width: 0.1, height: 0.1))
    let layout = try sample((0, 0, 0.125, 1), (0.375, 0, 0.25, 1))

    // Dragged to 0.3125, a sixteenth from the line at 0.25 and from the edge at 0.375.
    let resized = layout.resizingZone(
      layout.zones[0].id, .right, by: FractionalOffset(x: 0.1875, y: 0), rules: both)

    #expect(try frames(resized)[0] == rect(0, 0, 375, 1000))
  }

  @Test("a drag shorter than the snap reach still moves a zone when nothing else is near")
  func movesByLessThanTheReach() throws {
    let layout = try sample((0.2, 0.2, 0.4, 0.4))
    let id = layout.zones[0].id

    let moved = layout.movingZone(id, by: FractionalOffset(x: 0.01, y: -0.01), rules: near)
    let resized = layout.resizingZone(
      id, [.right, .bottom], by: FractionalOffset(x: 0.01, y: -0.01), rules: near)

    #expect(try frames(moved) == [rect(210, 190, 400, 400)])
    #expect(try frames(resized) == [rect(200, 200, 410, 390)])
  }
}
