import Testing
import ZoneModel

@Suite("Selecting a zone by key")
struct ZoneSelectionTests {
  private let layout = Layout.threeColumns
  private var ids: [ZoneID] { layout.zones.map(\.id) }

  @Test("a number selects the zone of that number")
  func selectsByNumber() {
    #expect(layout.zone(selecting: .number(1), from: nil) == ids[0])
    #expect(layout.zone(selecting: .number(3), from: ids[0]) == ids[2])
  }

  @Test("a number with no zone selects none")
  func ignoresANumberWithNoZone() {
    #expect(layout.zone(selecting: .number(.min), from: ids[0]) == nil)
    #expect(layout.zone(selecting: .number(0), from: ids[0]) == nil)
    #expect(layout.zone(selecting: .number(4), from: ids[0]) == nil)
  }

  @Test("next and previous walk the zones by number and go round")
  func walksTheZones() {
    #expect(layout.zone(selecting: .next, from: ids[0]) == ids[1])
    #expect(layout.zone(selecting: .next, from: ids[2]) == ids[0])
    #expect(layout.zone(selecting: .previous, from: ids[0]) == ids[2])
  }

  @Test("with no zone selected, next takes the first and previous the last")
  func startsAtAnEnd() {
    #expect(layout.zone(selecting: .next, from: nil) == ids[0])
    #expect(layout.zone(selecting: .previous, from: nil) == ids[2])
  }

  @Test("a layout with no zones has none to select")
  func hasNoneToSelect() throws {
    let empty = try Layout(name: "Empty", zones: [])

    #expect(empty.zone(selecting: .next, from: nil) == nil)
  }
}
