import Arranging
import Testing
import ZoneModel

@Suite("Where the menu bar panel goes")
struct PanelPlaceTests {
  private let area: ScreenRect

  init() throws {
    area = try ScreenRect(x: 0, y: 30, width: 1500, height: 900)
  }

  private func place(iconAt x: Double, y: Double = 0) throws -> PanelPlace {
    PanelPlace(under: try ScreenRect(x: x, y: y, width: 40, height: 30), in: area)
  }

  @Test("under the middle of its icon")
  func sitsUnderTheIcon() throws {
    let frame = try place(iconAt: 700).frame(width: 400, height: 500)
    #expect(try frame == ScreenRect(x: 520, y: 36, width: 400, height: 500))
  }

  @Test("inside the display for an icon near its side")
  func staysInside() throws {
    #expect(try place(iconAt: 1450).frame(width: 400, height: 500)?.x == 1092)
    #expect(try place(iconAt: 10).frame(width: 400, height: 500)?.x == 8)
  }

  @Test("no taller than the display has room for, nor than 820 points")
  func limitsItsHeight() throws {
    #expect(try place(iconAt: 700).tallest == 820)
    let small = PanelPlace(
      under: try ScreenRect(x: 700, y: 0, width: 40, height: 30),
      in: try ScreenRect(x: 0, y: 30, width: 1024, height: 600))
    #expect(small.tallest == 586)
    #expect(small.frame(width: 400, height: 900)?.height == 586)
  }

  @Test("under the menu bar where that comes down over a full-screen window")
  func clearsTheMenuBarInFullScreen() throws {
    let place = PanelPlace(
      under: try ScreenRect(x: 700, y: 0, width: 40, height: 30),
      in: try ScreenRect(x: 0, y: 0, width: 1500, height: 930))
    #expect(place.frame(width: 400, height: 500)?.y == 36)
  }
}
