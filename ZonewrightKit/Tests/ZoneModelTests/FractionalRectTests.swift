import Testing
import ZoneModel

@Suite("Fractional rectangle")
struct FractionalRectTests {
  @Test(
    "fractions outside 0 to 1 are rejected",
    arguments: [
      (-0.1, 0.0, 0.5, 0.5),
      (0.0, -0.1, 0.5, 0.5),
      (0.6, 0.0, 0.5, 0.5),
      (0.0, 0.6, 0.5, 0.5),
    ])
  func rejectsFractionsOutsideTheArea(x: Double, y: Double, width: Double, height: Double) {
    #expect(throws: GeometryError.outsideUsableArea) {
      try FractionalRect(x: x, y: y, width: width, height: height)
    }
  }

  @Test("a rectangle may cover the whole usable area")
  func acceptsTheWholeArea() throws {
    let whole = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    let usableArea = try ScreenRect(x: 10, y: 20, width: 300, height: 200)

    #expect(whole.frame(in: usableArea) == usableArea)
  }

  @Test("the last of nine columns is accepted although its fractions add up to a hair over 1")
  func acceptsRoundingErrorAtTheEdge() throws {
    let ninth = 1.0 / 9
    let start = (1...8).reduce(0.0) { sum, _ in sum + ninth }

    let last = try FractionalRect(x: start, y: start, width: ninth, height: ninth)

    #expect(last.x + last.width == 1)
    #expect(last.y + last.height == 1)
  }

  @Test("a start a hair before 0 becomes 0")
  func clampsRoundingErrorAtTheStart() throws {
    let bounds = try FractionalRect(x: -1e-16, y: -1e-16, width: 0.5, height: 0.5)

    #expect(bounds.x == 0)
    #expect(bounds.y == 0)
  }

  @Test("a start too near 0 to see becomes 0", arguments: [1e-200, 1e-10])
  func dropsATinyStart(start: Double) throws {
    let bounds = try FractionalRect(x: start, y: start, width: 0.5, height: 0.5)

    #expect(bounds.x == 0)
    #expect(bounds.y == 0)
  }

  @Test(
    "a size too small to see is rejected",
    arguments: [(1e-200, 0.5), (0.5, 1e-200), (1e-10, 0.5), (0.5, 1e-10)])
  func rejectsATinySize(width: Double, height: Double) {
    #expect(throws: GeometryError.emptySize) {
      try FractionalRect(x: 0.2, y: 0.2, width: width, height: height)
    }
  }

  @Test("a real overshoot is rejected even when it is small")
  func rejectsSmallOvershoot() {
    #expect(throws: GeometryError.outsideUsableArea) {
      try FractionalRect(x: 0.5, y: 0, width: 0.5001, height: 1)
    }
  }

  @Test(
    "a zero or negative size is rejected",
    arguments: [(0.0, 0.5), (0.5, 0.0), (-0.1, 0.5), (0.5, -0.1)])
  func rejectsEmptySize(width: Double, height: Double) {
    #expect(throws: GeometryError.emptySize) {
      try FractionalRect(x: 0.2, y: 0.2, width: width, height: height)
    }
  }

  @Test(
    "a number that is not finite is rejected",
    arguments: [
      (Double.nan, 0.0, 0.5, 0.5),
      (0.0, -Double.infinity, 0.5, 0.5),
      (0.0, 0.0, Double.infinity, 0.5),
      (0.0, 0.0, 0.5, Double.nan),
    ])
  func rejectsNonFiniteNumbers(x: Double, y: Double, width: Double, height: Double) {
    #expect(throws: GeometryError.notFinite) {
      try FractionalRect(x: x, y: y, width: width, height: height)
    }
  }

  @Test(
    "a sliver that starts at the far edge has no size left", arguments: [(1.0, 0.0), (0.0, 1.0)])
  func rejectsSliverAtTheFarEdge(x: Double, y: Double) {
    let sliver = 1e-10
    #expect(throws: GeometryError.emptySize) {
      try FractionalRect(
        x: x, y: y, width: x == 1 ? sliver : 0.5, height: y == 1 ? sliver : 0.5)
    }
  }
}
