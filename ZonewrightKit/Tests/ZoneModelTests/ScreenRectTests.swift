import Testing
import ZoneModel

@Suite("Screen rectangle")
struct ScreenRectTests {
  @Test("a zero or negative size is rejected", arguments: [(0.0, 10.0), (10.0, -1.0)])
  func rejectsEmptySize(width: Double, height: Double) {
    #expect(throws: GeometryError.emptySize) {
      try ScreenRect(x: 0, y: 0, width: width, height: height)
    }
  }

  @Test("a number that is not finite is rejected")
  func rejectsNonFiniteNumbers() {
    #expect(throws: GeometryError.notFinite) {
      try ScreenRect(x: .infinity, y: 0, width: 10, height: 10)
    }
  }

  @Test("a rectangle whose far edge is not finite is rejected")
  func rejectsNonFiniteFarEdge() {
    let huge = Double.greatestFiniteMagnitude
    #expect(throws: GeometryError.notFinite) {
      try ScreenRect(x: huge, y: 0, width: huge, height: 10)
    }
  }

  @Test("a rectangle whose bottom edge is not finite is rejected")
  func rejectsNonFiniteBottomEdge() {
    let huge = Double.greatestFiniteMagnitude
    #expect(throws: GeometryError.notFinite) {
      try ScreenRect(x: 0, y: huge, width: 10, height: huge)
    }
  }

  @Test("takes another size, held at the same part of its width and as far below its top")
  func takesAnotherSizeUnderThePointer() throws {
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    let free = try ScreenRect(x: 100, y: 100, width: 800, height: 600)

    let held = zone.resized(
      toSizeOf: free, heldAt: ScreenPoint(x: 600, y: 40), under: ScreenPoint(x: 700, y: 200))

    // A fifth of the way along: a fifth of 800 is 160.
    #expect(try held == ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("held lower than the new size is tall, it still ends up under the pointer")
  func staysUnderThePointerWhenShorter() throws {
    let zone = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    let free = try ScreenRect(x: 100, y: 100, width: 800, height: 600)

    let held = zone.resized(
      toSizeOf: free, heldAt: ScreenPoint(x: 600, y: 730), under: ScreenPoint(x: 900, y: 750))

    // Held 700 below the top, more than the 600 it now has, so by its last row of points.
    #expect(try held == ScreenRect(x: 740, y: 151, width: 800, height: 600))
    #expect(held.contains(ScreenPoint(x: 900, y: 750)))
  }

  @Test("the new place is in whole points")
  func takesWholePoints() throws {
    let zone = try ScreenRect(x: 0, y: 0, width: 300, height: 300)
    let free = try ScreenRect(x: 0, y: 0, width: 200, height: 100)

    let held = zone.resized(
      toSizeOf: free, heldAt: ScreenPoint(x: 100, y: 10.5), under: ScreenPoint(x: 500, y: 300.25))

    // A third of 200 is 66 and two thirds, which leaves 433 and a third. The top is at 289.75.
    #expect(try held == ScreenRect(x: 433, y: 290, width: 200, height: 100))
  }
}
