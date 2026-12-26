import Testing
import ZoneModel

@Suite("Adding, removing, naming and numbering zones")
struct ZoneListTests {
  private let quarters = EditRules(
    minimum: FractionalSize(width: 0.1, height: 0.2), grid: SnapGrid(columns: 4, rows: 4))

  private func drawn(
    _ layout: ZoneModel.Layout, _ fromX: Double, _ fromY: Double, _ toX: Double, _ toY: Double,
    rules: EditRules
  ) throws -> ScreenRect {
    let bounds = layout.drawnBounds(
      from: FractionalPoint(x: fromX, y: fromY), to: FractionalPoint(x: toX, y: toY), rules: rules)
    return Zone(bounds: bounds).frame(in: try rect(0, 0, 1000, 1000))
  }

  @Test("a zone drawn either way lies between the two corners, on the grid")
  func draws() throws {
    let layout = try sample()

    #expect(try drawn(layout, 0.27, 0.01, 0.74, 0.52, rules: quarters) == rect(250, 0, 500, 500))
    #expect(try drawn(layout, 0.74, 0.52, 0.27, 0.01, rules: quarters) == rect(250, 0, 500, 500))
    #expect(try drawn(layout, -0.5, 0.3, 0.2, 2, rules: EditRules()) == rect(0, 300, 200, 700))
  }

  @Test("a zone drawn smaller than the smallest size gets that size, on the display")
  func drawsSmall() throws {
    let free = quarters.withoutSnapping
    let layout = try sample()

    #expect(try drawn(layout, 0.5, 0.5, 0.51, 0.51, rules: free) == rect(500, 500, 100, 200))
    #expect(try drawn(layout, 0.99, 0.99, 1, 1, rules: free) == rect(900, 800, 100, 200))
    #expect(try drawn(layout, 0.5, 0.5, 0.49, 0.49, rules: free) == rect(400, 300, 100, 200))
  }

  @Test("a new zone goes to the middle, and moves aside from a zone already there")
  func placesNewZones() throws {
    var layout = try sample()
    for _ in 1...3 {
      layout = layout.adding(Zone(bounds: layout.newZoneBounds()))
    }

    #expect(
      try frames(layout) == [
        rect(250, 250, 500, 500), rect(300, 300, 500, 500), rect(350, 350, 500, 500),
      ])
  }

  @Test("an added zone gets the last number, and a removed one leaves no gap in the numbers")
  func addsAndRemoves() throws {
    let layout = try sample((0, 0, 0.5, 1), (0.5, 0, 0.5, 1))
    let zone = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))

    let added = layout.adding(zone)
    let removed = added.removingZone(layout.zones[0].id)

    #expect(added.zones == layout.zones + [zone])
    #expect(removed.zones == [layout.zones[1], zone])
    #expect(removed.removingZone(ZoneID()) == removed)
  }

  @Test("an added zone that is already there is not added again")
  func doesNotRepeatAZone() throws {
    let layout = try sample((0, 0, 0.5, 1))

    #expect(layout.adding(layout.zones[0]) == layout)
  }

  @Test("a duplicate is the same size a little down and right, with an id of its own")
  func duplicates() throws {
    let layout = try sample((0.1, 0.1, 0.25, 0.25))
      .renamingZone(ZoneID(), to: "ignored")
    let named = layout.renamingZone(layout.zones[0].id, to: "Notes")

    let copy = try #require(named.copy(ofZone: named.zones[0].id))

    #expect(copy.id != named.zones[0].id)
    #expect(copy.name == "Notes")
    #expect(try frames(named.adding(copy))[1] == rect(140, 140, 250, 250))
  }

  @Test("a duplicate of a zone in the far corner goes up and left, staying on the display")
  func duplicatesInTheCorner() throws {
    let layout = try sample((0.75, 0.75, 0.25, 0.25))

    let copy = try #require(layout.copy(ofZone: layout.zones[0].id))

    #expect(try frames(layout.adding(copy))[1] == rect(710, 710, 250, 250))
    #expect(layout.copy(ofZone: ZoneID()) == nil)
  }

  @Test("a duplicate with no room to move is a little smaller, so that both can be seen")
  func duplicatesAWholeDisplayZone() throws {
    let layout = try sample((0, 0, 1, 1))

    let copy = try #require(layout.copy(ofZone: layout.zones[0].id))

    #expect(try frames(layout.adding(copy))[1] == rect(40, 40, 960, 960))
  }

  @Test("a zone's name loses the spaces around it, and an empty one is no name")
  func renames() throws {
    let layout = try sample((0, 0, 0.5, 1))
    let id = layout.zones[0].id

    #expect(layout.renamingZone(id, to: "  Mail \n").zones[0].name == "Mail")
    #expect(layout.renamingZone(id, to: "Mail").renamingZone(id, to: "  ").zones[0].name == nil)
  }

  @Test("a zone's name loses what is not seen but breaks lines or turns text around")
  func cleansAName() throws {
    let layout = try sample((0, 0, 0.5, 1))
    let id = layout.zones[0].id

    #expect(layout.renamingZone(id, to: "\u{202E}Ma\nil\u{2069}").zones[0].name == "Mail")
    #expect(layout.renamingZone(id, to: "\u{202E}\t").zones[0].name == nil)
  }

  @Test(
    "a new number moves a zone in the order, and others move up or down",
    arguments: [(1, "cab"), (2, "acb"), (3, "abc"), (0, "cab"), (9, "abc"), (Int.min, "cab")])
  func renumbers(number: Int, order: String) throws {
    var layout = try sample((0, 0, 0.3, 1), (0.3, 0, 0.3, 1), (0.6, 0, 0.3, 1))
    for (zone, name) in zip(layout.zones, ["a", "b", "c"]) {
      layout = layout.renamingZone(zone.id, to: name)
    }

    let after = layout.renumberingZone(layout.zones[2].id, to: number)

    #expect(after.zones.compactMap(\.name).joined() == order)
  }
}
