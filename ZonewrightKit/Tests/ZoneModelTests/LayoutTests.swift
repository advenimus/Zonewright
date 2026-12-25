import Testing
import ZoneModel

@Suite("Layout")
struct LayoutTests {
  @Test("two zones with the same id are rejected, because rules and records point at zones by id")
  func rejectsRepeatedZoneIDs() throws {
    let left = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 0.5, height: 1))
    let copy = Zone(id: left.id, bounds: try FractionalRect(x: 0.5, y: 0, width: 0.5, height: 1))

    #expect(throws: LayoutError.repeatedZone(left.id)) {
      try Layout(name: "Halves", zones: [left, copy])
    }
  }

  @Test("zones made separately get their own ids and keep their order")
  func keepsZoneOrder() throws {
    let left = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 0.5, height: 1))
    let right = Zone(bounds: try FractionalRect(x: 0.5, y: 0, width: 0.5, height: 1))

    let layout = try Layout(name: "Halves", zones: [right, left])

    #expect(layout.zones == [right, left])
  }
}
