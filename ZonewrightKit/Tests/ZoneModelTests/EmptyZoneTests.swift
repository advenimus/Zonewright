import Testing
import ZoneModel

/// Three columns of 500 points in an area of 1500 by 900 at the origin.
@Suite("The first empty zone")
struct EmptyZoneTests {
  private func number(besides windows: [[Double]]) throws -> Int? {
    let zones = Layout.threeColumns.zones
    let area = ZonedArea(
      zones: zones, usableArea: try ScreenRect(x: 0, y: 0, width: 1500, height: 900))
    let windows = try windows.map {
      try ScreenRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3])
    }
    let empty = area.firstEmptyZone(besides: windows)
    return zones.firstIndex { $0.id == empty?.id }.map { $0 + 1 }
  }

  @Test("is the first by number that no window covers")
  func findsTheFirst() throws {
    #expect(try number(besides: []) == 1)
    #expect(try number(besides: [[0, 0, 500, 900]]) == 2)
    #expect(try number(besides: [[500, 0, 500, 900], [0, 0, 500, 900]]) == 3)
    #expect(try number(besides: [[0, 0, 1000, 900]]) == 3)
  }

  @Test("counts a window a little smaller than its zone, but not one that is somewhere over it")
  func allowsForSizesInSteps() throws {
    #expect(try number(besides: [[0, 0, 490, 880]]) == 2)
    #expect(try number(besides: [[50, 50, 400, 700]]) == 1)
  }

  @Test("is none when a window fills the display")
  func findsNone() throws {
    #expect(try number(besides: [[0, 0, 1500, 900]]) == nil)
  }
}
