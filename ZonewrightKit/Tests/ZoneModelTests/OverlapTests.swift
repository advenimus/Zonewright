import Testing
import ZoneModel

@Suite("Overlap and containment")
struct OverlapTests {
  @Test("the overlap of two rectangles is the area they share, in square points")
  func measuresSharedArea() throws {
    let first = try ScreenRect(x: 0, y: 0, width: 100, height: 100)
    let second = try ScreenRect(x: 60, y: 90, width: 100, height: 100)

    #expect(first.overlap(with: second) == 400)
  }

  @Test("rectangles that only touch, or are apart both ways, do not overlap")
  func apartMeansZero() throws {
    let first = try ScreenRect(x: 0, y: 0, width: 100, height: 100)

    #expect(try first.overlap(with: ScreenRect(x: 100, y: 0, width: 50, height: 50)) == 0)
    #expect(try first.overlap(with: ScreenRect(x: 300, y: 300, width: 50, height: 50)) == 0)
  }

  @Test("a rectangle that sticks out is moved, not resized, until it is inside")
  func movesInside() throws {
    let area = try ScreenRect(x: 10, y: 30, width: 1000, height: 800)
    let pastFarCorner = try ScreenRect(x: 900, y: 700, width: 300, height: 200)
    let beforeNearCorner = try ScreenRect(x: -50, y: 0, width: 300, height: 200)
    let inside = try ScreenRect(x: 100, y: 100, width: 300, height: 200)

    #expect(
      try pastFarCorner.moved(inside: area) == ScreenRect(x: 710, y: 630, width: 300, height: 200))
    #expect(
      try beforeNearCorner.moved(inside: area) == ScreenRect(x: 10, y: 30, width: 300, height: 200))
    #expect(inside.moved(inside: area) == inside)
  }

  @Test(
    "a rectangle larger than the area keeps its top-left corner, where the title bar is, inside")
  func keepsTitleBarReachable() throws {
    let area = try ScreenRect(x: 10, y: 30, width: 1000, height: 800)
    let huge = try ScreenRect(x: 400, y: 400, width: 1200, height: 900)

    #expect(try huge.moved(inside: area) == ScreenRect(x: 10, y: 30, width: 1200, height: 900))
  }

  @Test(
    "rectangles apart on only one axis do not overlap", arguments: [(300.0, 0.0), (0.0, 300.0)])
  func apartOnOneAxisMeansZero(x: Double, y: Double) throws {
    let first = try ScreenRect(x: 0, y: 0, width: 100, height: 100)
    let second = try ScreenRect(x: x, y: y, width: 50, height: 50)

    #expect(first.overlap(with: second) == 0)
    #expect(second.overlap(with: first) == 0)
  }
}
