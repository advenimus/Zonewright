import Testing
import ZoneModel

@Suite("Where each zone's number goes on the canvas")
struct NumberAreaTests {
  /// The area of each zone's number in zone order, on a canvas 1000 wide and 500 high, where a
  /// number takes 40 points and needs as much room.
  private func areas(_ layout: ZoneModel.Layout, selected: Int? = nil) throws -> [ScreenRect] {
    let found = layout.numberAreas(
      on: try rect(0, 0, 1000, 500), selected: selected.map { layout.zones[$0].id }
    ) { min($0.width, $0.height) >= 40 ? 40 : 0 }
    return try layout.zones.map { try #require(found[$0.id]) }
  }

  private func expectMiddle(
    of area: ScreenRect, _ x: Double, _ y: Double, sourceLocation: SourceLocation = #_sourceLocation
  ) {
    #expect(abs(area.x + area.width / 2 - x) < 0.001, sourceLocation: sourceLocation)
    #expect(abs(area.y + area.height / 2 - y) < 0.001, sourceLocation: sourceLocation)
  }

  @Test("zones that do not overlap keep their number in their own middle")
  func apart() throws {
    let found = try areas(try sample((0, 0, 0.5, 1), (0.5, 0, 0.5, 1)))

    #expect(found == [try rect(0, 0, 500, 500), try rect(500, 0, 500, 500)])
  }

  @Test("a zone covered in its middle has its number on the largest part still in view")
  func coveredMiddle() throws {
    // The small zone runs from 300 to 500 across and 200 to 300 down.
    let found = try areas(try sample((0, 0, 1, 1), (0.3, 0.4, 0.2, 0.2)))

    #expect(found == [try rect(500, 0, 500, 500), try rect(300, 200, 200, 100)])
  }

  @Test("a zone covered away from its middle keeps its number there")
  func coveredCorner() throws {
    let found = try areas(try sample((0, 0, 1, 1), (0, 0, 0.2, 0.2)))

    #expect(found.first == (try rect(0, 0, 1000, 500)))
  }

  @Test("a zone with no part in view has its number clear of the others")
  func hidden() throws {
    let third = 1.0 / 3
    let found = try areas(
      try sample((0, 0, third, 1), (third, 0, third, 1), (2 * third, 0, third, 1), (0, 0, 1, 1)))

    // The second column's number is in the middle of the canvas, so this one is above it.
    expectMiddle(of: found[1], 500, 250)
    expectMiddle(of: found[3], 500, 125)
  }

  @Test("of two zones in one place, the one below moves its number, and selecting swaps them")
  func sameZones() throws {
    let layout = try sample((0, 0, 0.5, 1), (0, 0, 0.5, 1))

    let found = try areas(layout)
    expectMiddle(of: found[0], 250, 125)
    expectMiddle(of: found[1], 250, 250)

    let selected = try areas(layout, selected: 0)
    expectMiddle(of: selected[0], 250, 250)
    expectMiddle(of: selected[1], 250, 125)
  }

  @Test("of three zones in one place, no two numbers share a spot")
  func threeInOnePlace() throws {
    let half = (0.0, 0.0, 0.5, 1.0)
    let found = try areas(try sample(half, half, half))

    // From the front: the middle, above it, below it.
    expectMiddle(of: found[2], 250, 250)
    expectMiddle(of: found[1], 250, 125)
    expectMiddle(of: found[0], 250, 375)
  }

  @Test("numbers that fill the halves go on to the ninths")
  func sixInOnePlace() throws {
    let half = (0.0, 0.0, 0.5, 1.0)
    let found = try areas(try sample(half, half, half, half, half, half))

    // The middle, the halves above, below, left and right of it, and then the top of the grid.
    expectMiddle(of: found[5], 250, 250)
    expectMiddle(of: found[4], 250, 125)
    expectMiddle(of: found[3], 250, 375)
    expectMiddle(of: found[2], 125, 250)
    expectMiddle(of: found[1], 375, 250)
    expectMiddle(of: found[0], 250, 500.0 / 6)
  }

  @Test("a zone under one whose number moved stays clear of the whole of it")
  func underAMovedNumber() throws {
    // The small zone takes the middle of the one 600 wide, whose number moves to its left.
    let found = try areas(try sample((0, 0, 1, 1), (0, 0, 0.6, 1), (0.25, 0.4, 0.1, 0.2)))

    expectMiddle(of: found[2], 300, 250)
    expectMiddle(of: found[1], 125, 250)
    expectMiddle(of: found[0], 800, 250)
  }

  @Test("a hidden number goes beside the one over it where there is no room above or below")
  func hiddenInALowZone() throws {
    // 70 points high, so neither half above the other has room for a number.
    let found = try areas(try sample((0, 0, 0.5, 0.14), (0, 0, 0.5, 0.14)))

    expectMiddle(of: found[0], 125, 35)
    expectMiddle(of: found[1], 250, 35)
  }

  @Test("a part in view too thin for a number is passed over")
  func thinPart() throws {
    // 20 points of the lower zone are in view, at the left.
    let found = try areas(try sample((0, 0, 1, 1), (0.02, 0, 0.98, 1)))

    expectMiddle(of: found[0], 500, 125)
  }
}
