import Testing
import ZoneModel

@Suite("Moving between displays' zones")
struct ZonedAreaTests {
  private let from: ZonedArea
  private let to: ZonedArea

  /// Three columns on a 1500 point wide area, and two on a wider one to its right.
  init() throws {
    from = ZonedArea(
      zones: try Self.columns(3).zones,
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900))
    to = ZonedArea(
      zones: try Self.columns(2).zones,
      usableArea: try ScreenRect(x: 1500, y: 0, width: 3000, height: 1800))
  }

  private static func columns(_ count: Int) throws -> Layout {
    let width = 1 / Double(count)
    let zones = try (0..<count).map { index in
      Zone(bounds: try FractionalRect(x: Double(index) * width, y: 0, width: width, height: 1))
    }
    return try Layout(name: "Columns", zones: zones)
  }

  @Test("a window in a zone goes to the zone with the same number")
  func goesToTheSameNumber() throws {
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)

    let frame = from.frame(for: zone, foundBy: zone, movingTo: to)

    #expect(frame == (try ScreenRect(x: 3000, y: 0, width: 1500, height: 1800)))
  }

  @Test("a zone number the other display does not have gives the same relative place instead")
  func keepsItsPlaceWhenTheNumberIsMissing() throws {
    let zone = try ScreenRect(x: 1000, y: 30, width: 500, height: 900)

    let frame = from.frame(for: zone, foundBy: zone, movingTo: to)

    #expect(frame == (try ScreenRect(x: 3500, y: 0, width: 1000, height: 1800)))
  }

  @Test("a window more than a point off every zone keeps its relative place")
  func keepsItsPlaceOutsideZones() throws {
    let window = try ScreenRect(x: 501, y: 30, width: 500, height: 900)

    let frame = from.frame(for: window, foundBy: window, movingTo: to)

    #expect(frame == (try ScreenRect(x: 2502, y: 0, width: 1000, height: 1800)))
  }

  @Test("neighbouring windows still share an edge on the other display")
  func keepsSharedEdges() throws {
    let narrow = ZonedArea(
      zones: [], usableArea: try ScreenRect(x: 0, y: 0, width: 1001, height: 701))
    let left = try ScreenRect(x: 0, y: 30, width: 500, height: 900)
    let right = try ScreenRect(x: 500, y: 30, width: 1000, height: 900)

    let movedLeft = from.frame(for: left, foundBy: left, movingTo: narrow)
    let movedRight = from.frame(for: right, foundBy: right, movingTo: narrow)

    #expect(movedRight.x == movedLeft.x + movedLeft.width)
    #expect(movedLeft.x == 0 && movedRight.x + movedRight.width == 1001)
  }

  @Test("a window larger than the display, or partly off it, arrives inside the other one")
  func staysOnTheDisplay() throws {
    let window = try ScreenRect(x: -300, y: 500, width: 1800, height: 600)

    let frame = from.frame(for: window, foundBy: window, movingTo: to)

    #expect(frame == (try ScreenRect(x: 1500, y: 600, width: 3000, height: 1200)))
  }
}
