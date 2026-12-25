import Testing
import ZoneModel

@Suite("Stepping from zone to zone")
struct ZoneStepTests {
  @Test("a window in a zone steps to the zone beside it")
  func stepsBeside() throws {
    let area = try SampleLayout.threeColumns.area()

    #expect(area.step(.right, from: try area.frame(1)) == (try area.frame(2)))
    #expect(area.step(.left, from: try area.frame(3)) == (try area.frame(2)))
  }

  @Test("at the edge there is no step")
  func stopsAtTheEdge() throws {
    let area = try SampleLayout.threeColumns.area()

    #expect(area.step(.left, from: try area.frame(1)) == nil)
    #expect(area.step(.right, from: try area.frame(3)) == nil)
    #expect(area.step(.up, from: try area.frame(2)) == nil)
    #expect(area.step(.down, from: try area.frame(2)) == nil)
  }

  @Test(
    "a step goes to the nearest centre among the zones beside it, not to one mostly above or below",
    arguments: [
      // The top left zone and the bottom left one have centres 50 points apart sideways.
      (1, Direction.right, 2), (1, .down, 3), (2, .down, 4), (2, .left, 1),
      (3, .right, 4), (3, .up, 1), (4, .up, 2), (4, .left, 3),
    ])
  func goesSidewaysInUnevenRows(start: Int, direction: Direction, end: Int) throws {
    let area = try SampleLayout.unevenRows.area()

    #expect(area.step(direction, from: try area.frame(start)) == (try area.frame(end)))
  }

  @Test("a zone in the other row is not further right only because its centre is")
  func staysAtTheEdgeOfUnevenRows() throws {
    let area = try SampleLayout.unevenRows.area()

    #expect(area.step(.right, from: try area.frame(2)) == nil)
  }

  @Test("of two zones just as near, the one with the lower number is taken")
  func takesTheLowerNumber() throws {
    let area = try SampleLayout.mainAndStack.area()

    #expect(area.step(.right, from: try area.frame(1)) == (try area.frame(2)))
    #expect(area.step(.left, from: try area.frame(3)) == (try area.frame(1)))
  }

  @Test("zones beside a tall one count on a tall display too, where they are more up than sideways")
  func stepsOnATallDisplay() throws {
    let area = try SampleLayout.mainAndStack.area(on: [0, 0, 900, 2400])

    #expect(area.step(.right, from: try area.frame(1)) == (try area.frame(2)))
  }

  @Test("a zone that is only diagonal is reached when none is beside")
  func stepsDiagonally() throws {
    let area = try SampleLayout.diagonal.area()

    #expect(area.step(.right, from: try area.frame(1)) == (try area.frame(2)))
    #expect(area.step(.left, from: try area.frame(2)) == (try area.frame(1)))
    // Its centre is further right than down.
    #expect(area.step(.down, from: try area.frame(1)) == nil)
  }

  @Test("overlapping zones are stepped through in the order of their centres")
  func stepsThroughOverlappingZones() throws {
    let area = try SampleLayout.overlapping.area()

    #expect(area.step(.right, from: try area.frame(1)) == (try area.frame(2)))
    #expect(area.step(.right, from: try area.frame(2)) == (try area.frame(3)))
    #expect(area.step(.left, from: try area.frame(3)) == (try area.frame(2)))
    #expect(area.step(.left, from: try area.frame(2)) == (try area.frame(1)))
  }

  @Test("a layout with one zone takes a window that is outside it and has nowhere else to go")
  func staysInTheOnlyZone() throws {
    let area = try SampleLayout.oneZone.area()

    for direction in [Direction.left, .right, .up, .down] {
      #expect(area.step(direction, from: try area.frame(1)) == nil)
      let free = try ScreenRect(x: 100, y: 100, width: 300, height: 200)
      #expect(area.step(direction, from: free) == (try area.frame(1)))
    }
  }

  @Test(
    "a window in no zone goes to the zone with the nearest centre, whatever the direction",
    arguments: [
      ([900.0, 100, 500, 300], 3), ([600, 200, 300, 300], 2), ([100, 100, 800, 600], 1),
    ])
  func entersTheNearestZone(window: [Double], number: Int) throws {
    let area = try SampleLayout.threeColumns.area()

    for direction in [Direction.left, .right, .up, .down] {
      #expect(area.step(direction, from: try .init(window)) == (try area.frame(number)))
    }
  }

  @Test("a layout without zones has no step")
  func hasNoZones() throws {
    let area = ZonedArea(
      zones: [], usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900))

    #expect(area.step(.left, from: try .init([100, 100, 800, 600])) == nil)
  }

  @Test(
    "a window larger than its zone is still in it, wherever it was kept on screen",
    arguments: [
      // 700 wide in columns of 500, from the left of its zone or kept inside the right edge.
      ([0.0, 30, 700, 900], Direction.right, 2 as Int?), ([800, 30, 700, 900], .left, 2),
      ([800, 30, 700, 900], .right, nil), ([0, 30, 700, 900], .left, nil),
    ])
  func allowsForAMinimumSize(window: [Double], direction: Direction, number: Int?) throws {
    let area = try SampleLayout.threeColumns.area()

    let expected = try number.map { try area.frame($0) }
    #expect(area.step(direction, from: try .init(window)) == expected)
  }

  @Test("a window that keeps its size in whole lines of text, a little under its zone, is in it")
  func allowsForWholeLines() throws {
    let area = try SampleLayout.threeColumns.area()

    let window = try ScreenRect(x: 500, y: 30, width: 494, height: 883)

    #expect(area.step(.right, from: window) == (try area.frame(3)))
  }

  @Test("a window over several zones goes to the next centre from its own middle")
  func stepsFromSeveralZones() throws {
    let area = try SampleLayout.threeColumns.area()

    #expect(area.step(.right, from: area.usableArea) == (try area.frame(3)))
    #expect(area.step(.left, from: area.usableArea) == (try area.frame(1)))
    let firstTwo = try ScreenRect(x: 0, y: 30, width: 1000, height: 900)
    #expect(area.step(.right, from: firstTwo) == (try area.frame(2)))
    #expect(area.step(.left, from: firstTwo) == (try area.frame(1)))
  }
}
