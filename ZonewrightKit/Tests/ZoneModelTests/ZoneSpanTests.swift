import Testing
import ZoneModel

@Suite("Expanding and shrinking by zones")
struct ZoneSpanTests {
  @Test("expanding covers the next zone too, one at a time, up to the edge")
  func expandsOneByOne() throws {
    let area = try SampleLayout.threeColumns.area()

    let two = try #require(area.expand(.right, from: try area.frame(1)))
    #expect(two == (try .init([0, 30, 1000, 900])))
    let all = try #require(area.expand(.right, from: two))
    #expect(all == (try .init([0, 30, 1500, 900])))
    #expect(area.expand(.right, from: all) == nil)
  }

  @Test("a window can expand to either side")
  func expandsToTheOtherSide() throws {
    let area = try SampleLayout.threeColumns.area()

    let lastTwo = area.expand(.left, from: try area.frame(3))
    #expect(lastTwo == (try .init([500, 30, 1000, 900])))
    #expect(area.expand(.up, from: try area.frame(2)) == nil)
  }

  @Test("two zones of a grid expand over the row below them")
  func expandsOverARow() throws {
    let area = try SampleLayout.grid.area()

    let row = try #require(area.expand(.right, from: try area.frame(1)))
    #expect(row == (try .init([0, 30, 1500, 450])))
    #expect(area.expand(.down, from: row) == area.usableArea)
  }

  @Test("in uneven rows the window stays one rectangle around the zones it covers")
  func expandsInUnevenRows() throws {
    let area = try SampleLayout.unevenRows.area()

    #expect(area.expand(.down, from: try area.frame(1)) == (try .init([0, 30, 600, 900])))
    #expect(area.expand(.up, from: try area.frame(4)) == (try .init([500, 30, 1000, 900])))
  }

  @Test("overlapping zones are covered in the order of their centres")
  func expandsOverOverlappingZones() throws {
    let area = try SampleLayout.overlapping.area()

    let two = try #require(area.expand(.right, from: try area.frame(1)))
    #expect(two == (try .init([0, 30, 1050, 900])))
    #expect(area.expand(.right, from: two) == area.usableArea)
  }

  @Test("a zone over all the others is not the next one, as long as there is another")
  func passesOverALargeZone() throws {
    let area = try SampleLayout.columnsAndAll.area()

    // The centre of the large zone is that of the middle column.
    #expect(area.expand(.right, from: try area.frame(1)) == (try .init([0, 30, 1000, 900])))
    #expect(area.expand(.right, from: try area.frame(2)) == (try .init([500, 30, 1000, 900])))
  }

  @Test("nor when its centre is nearer than that of the next zone")
  func passesOverANearerLargeZone() throws {
    let area = try SampleLayout.fourColumnsAndAll.area()

    let three = area.expand(.right, from: try .init([0, 30, 750, 900]))
    #expect(three == (try .init([0, 30, 1125, 900])))
  }

  @Test("a small zone expands into the one around it, which has nothing further")
  func expandsIntoTheZoneAround() throws {
    let area = try SampleLayout.nested.area()

    for direction in [Direction.left, .right, .up, .down] {
      #expect(area.expand(direction, from: try area.frame(2)) == area.usableArea)
      #expect(area.expand(direction, from: try area.frame(1)) == nil)
    }
  }

  @Test("a window in no zone goes to the nearest one, and one zone has nothing to expand to")
  func expandsFromNoZone() throws {
    let area = try SampleLayout.oneZone.area()

    #expect(area.expand(.left, from: try .init([10, 100, 300, 200])) == area.usableArea)
    #expect(area.expand(.left, from: area.usableArea) == nil)
  }

  @Test("shrinking gives up the zone at that side, down to one zone")
  func shrinksOneByOne() throws {
    let area = try SampleLayout.threeColumns.area()

    let firstTwo = try #require(area.shrink(.right, from: area.usableArea))
    #expect(firstTwo == (try .init([0, 30, 1000, 900])))
    #expect(area.shrink(.left, from: firstTwo) == (try area.frame(2)))
    #expect(area.shrink(.right, from: firstTwo) == (try area.frame(1)))
    #expect(area.shrink(.right, from: try area.frame(1)) == nil)
    #expect(area.shrink(.left, from: try area.frame(1)) == nil)
  }

  @Test("zones side by side cannot shrink from above or below")
  func keepsZonesThatReachBothSides() throws {
    let area = try SampleLayout.threeColumns.area()

    #expect(area.shrink(.up, from: area.usableArea) == nil)
    #expect(area.shrink(.down, from: area.usableArea) == nil)
  }

  @Test("all zones that reach the side go at once")
  func givesUpAWholeSide() throws {
    let grid = try SampleLayout.grid.area()
    let stack = try SampleLayout.mainAndStack.area()

    #expect(grid.shrink(.down, from: grid.usableArea) == (try .init([0, 30, 1500, 450])))
    #expect(stack.shrink(.right, from: stack.usableArea) == (try stack.frame(1)))
    #expect(stack.shrink(.left, from: stack.usableArea) == (try .init([750, 30, 750, 900])))
    // The tall zone reaches the bottom too.
    #expect(stack.shrink(.down, from: stack.usableArea) == (try stack.frame(2)))
  }

  @Test("a window over all columns gives one up, even where one zone covers them all")
  func shrinksFromAZoneOverOthers() throws {
    let area = try SampleLayout.columnsAndAll.area()

    #expect(area.shrink(.right, from: area.usableArea) == (try .init([0, 30, 1000, 900])))
  }

  @Test("a window in one zone does not shrink into a small one within it")
  func keepsAZoneAroundAnother() throws {
    let area = try SampleLayout.nested.area()

    for direction in [Direction.left, .right, .up, .down] {
      #expect(area.shrink(direction, from: area.usableArea) == nil)
    }
  }

  @Test("a window in no zone has none to give up")
  func hasNothingToGiveUp() throws {
    let area = try SampleLayout.threeColumns.area()

    #expect(area.shrink(.right, from: try .init([100, 100, 800, 600])) == nil)
  }
}
