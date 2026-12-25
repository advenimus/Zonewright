import Testing
import ZoneModel

@Suite("Zone frame")
struct ZoneFrameTests {
  @Test("a zone stored as fractions resolves to its rectangle on a 3840 x 1080 area")
  func resolvesFractionsOnWideDisplay() throws {
    let zone = Zone(bounds: try FractionalRect(x: 0.25, y: 0.5, width: 0.5, height: 0.5))
    let usableArea = try ScreenRect(x: 0, y: 0, width: 3840, height: 1080)

    let expected = try ScreenRect(x: 960, y: 540, width: 1920, height: 540)

    #expect(zone.frame(in: usableArea) == expected)
  }

  @Test("a zone is offset by a usable area that starts below the menu bar on a display to the left")
  func offsetsByUsableAreaOrigin() throws {
    let zone = Zone(bounds: try FractionalRect(x: 0.5, y: 0.25, width: 0.5, height: 0.75))
    let usableArea = try ScreenRect(x: -1920, y: 40, width: 1920, height: 1000)
    let expected = try ScreenRect(x: -960, y: 290, width: 960, height: 750)

    #expect(zone.frame(in: usableArea) == expected)
  }

  @Test("neighbouring zones share an edge on a whole point when the display does not divide evenly")
  func neighboursShareAnEdge() throws {
    let usableArea = try ScreenRect(x: 0, y: 0, width: 1000, height: 100)
    let first = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1.0 / 3, height: 1))
    let second = Zone(bounds: try FractionalRect(x: 1.0 / 3, y: 0, width: 1.0 / 3, height: 1))
    let third = Zone(bounds: try FractionalRect(x: 2.0 / 3, y: 0, width: 1.0 / 3, height: 1))

    #expect(try first.frame(in: usableArea) == ScreenRect(x: 0, y: 0, width: 333, height: 100))
    #expect(try second.frame(in: usableArea) == ScreenRect(x: 333, y: 0, width: 334, height: 100))
    #expect(try third.frame(in: usableArea) == ScreenRect(x: 667, y: 0, width: 333, height: 100))
  }

  @Test("neighbours still share an edge when rounding errors put it on both sides of a half point")
  func neighboursShareAnEdgeAtAHalfPoint() throws {
    let usableArea = try ScreenRect(x: 0, y: 0, width: 1005, height: 100)
    let left = Zone(bounds: try FractionalRect(x: 0.2, y: 0, width: 0.7, height: 1))
    let right = Zone(bounds: try FractionalRect(x: 0.9, y: 0, width: 0.1, height: 1))

    #expect(try left.frame(in: usableArea) == ScreenRect(x: 201, y: 0, width: 704, height: 100))
    #expect(try right.frame(in: usableArea) == ScreenRect(x: 905, y: 0, width: 100, height: 100))
  }

  @Test("a zone thinner than a point still gets a frame one point wide and high")
  func thinZoneKeepsOnePoint() throws {
    let usableArea = try ScreenRect(x: 0, y: 0, width: 1000, height: 1000)
    let sliver = Zone(bounds: try FractionalRect(x: 0.5, y: 0.5, width: 0.0001, height: 0.0001))

    #expect(try sliver.frame(in: usableArea) == ScreenRect(x: 500, y: 500, width: 1, height: 1))
  }

  @Test("stacked zones share an edge on a whole point when the display has an odd height")
  func stackedZonesShareAnEdge() throws {
    let usableArea = try ScreenRect(x: 0, y: 0, width: 100, height: 1001)
    let top = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 0.5))
    let bottom = Zone(bounds: try FractionalRect(x: 0, y: 0.5, width: 1, height: 0.5))

    #expect(try top.frame(in: usableArea) == ScreenRect(x: 0, y: 0, width: 100, height: 501))
    #expect(try bottom.frame(in: usableArea) == ScreenRect(x: 0, y: 501, width: 100, height: 500))
  }

  @Test("stacked zones share an edge when rounding errors put it on both sides of a half point")
  func stackedZonesShareAnEdgeAtAHalfPoint() throws {
    let usableArea = try ScreenRect(x: 0, y: 0, width: 100, height: 1005)
    let top = Zone(bounds: try FractionalRect(x: 0, y: 0.2, width: 1, height: 0.7))
    let bottom = Zone(bounds: try FractionalRect(x: 0, y: 0.9, width: 1, height: 0.1))

    #expect(try top.frame(in: usableArea) == ScreenRect(x: 0, y: 201, width: 100, height: 704))
    #expect(try bottom.frame(in: usableArea) == ScreenRect(x: 0, y: 905, width: 100, height: 100))
  }
}
