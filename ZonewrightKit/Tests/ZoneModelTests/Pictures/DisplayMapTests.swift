import Testing
import ZoneModel

@Suite("Displays drawn as they stand")
struct DisplayMapTests {
  private let wide = try! ScreenRect(x: 0, y: 0, width: 4000, height: 1000)

  private func map(_ displays: [ScreenRect]) -> DisplayMap {
    DisplayMap(displays, width: 600, height: 200, gap: 20, caption: 40)
  }

  @Test("one display is as large as fits, with its caption under it")
  func fitsOne() throws {
    let map = map([wide])

    #expect(map.frames == [try ScreenRect(x: 0, y: 0, width: 600, height: 150)])
    #expect(map.width == 600)
    #expect(map.height == 190)
  }

  @Test("displays beside each other keep one scale and their heights, with a gap between them")
  func standsSideBySide() throws {
    let laptop = try ScreenRect(x: 4000, y: 500, width: 1800, height: 1000)
    let map = map([wide, laptop])

    // 580 points for 5800 of the displays.
    #expect(
      map.frames == [
        try ScreenRect(x: 0, y: 0, width: 400, height: 100),
        try ScreenRect(x: 420, y: 50, width: 180, height: 100),
      ])
    #expect(map.width == 600)
    #expect(map.height == 190)
  }

  @Test("a display under another leaves room for the caption between them, in any order")
  func standsBelow() throws {
    let above = try ScreenRect(x: 0, y: -2000, width: 2000, height: 1000)
    let below = try ScreenRect(x: 500, y: -1000, width: 1000, height: 1000)
    let map = map([below, above])

    #expect(
      map.frames == [
        try ScreenRect(x: 50, y: 160, width: 100, height: 100),
        try ScreenRect(x: 0, y: 0, width: 200, height: 100),
      ])
    #expect(map.height == 300)
  }

  @Test("each of three in a row is set apart from the one before it")
  func standsInARow() throws {
    let displays = try [0.0, 1000, 2000].map {
      try ScreenRect(x: $0, y: 0, width: 1000, height: 1000)
    }

    #expect(map(displays).frames.map(\.x) == [0, 207, 413])
    #expect(map(displays).width == 600)
  }

  @Test("no display makes an empty picture")
  func holdsNone() {
    let map = map([])

    #expect(map.frames == [])
    #expect(map.width == 0)
    #expect(map.height == 0)
  }
}
