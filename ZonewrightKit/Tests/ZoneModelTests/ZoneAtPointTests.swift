import Testing
import ZoneModel

@Suite("Zone at a point")
struct ZoneAtPointTests {
  private let area: ScreenRect
  private let left: Zone
  private let right: Zone
  private let center: Zone
  private let layout: Layout

  /// Two halves with a small zone over the middle of both, on a 1000 by 800 area at (100, 30).
  init() throws {
    area = try ScreenRect(x: 100, y: 30, width: 1000, height: 800)
    left = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 0.5, height: 1))
    right = Zone(bounds: try FractionalRect(x: 0.5, y: 0, width: 0.5, height: 1))
    center = Zone(bounds: try FractionalRect(x: 0.4, y: 0.4, width: 0.2, height: 0.2))
    layout = try Layout(name: "Halves", zones: [left, right, center])
  }

  @Test("the zone around a point is found")
  func findsTheZone() {
    #expect(layout.zone(at: ScreenPoint(x: 200, y: 100), in: area) == left)
    #expect(layout.zone(at: ScreenPoint(x: 900, y: 700), in: area) == right)
  }

  @Test("where zones overlap the smallest one is found, whatever its place in the order")
  func prefersTheSmallest() throws {
    let point = ScreenPoint(x: 600, y: 430)
    let reordered = try Layout(name: "Halves", zones: [center, left, right])

    #expect(layout.zone(at: point, in: area) == center)
    #expect(reordered.zone(at: point, in: area) == center)
  }

  @Test("a point on the line between two zones belongs to the one after it")
  func givesAnEdgeToOneZone() {
    #expect(layout.zone(at: ScreenPoint(x: 599.5, y: 100), in: area) == left)
    #expect(layout.zone(at: ScreenPoint(x: 600, y: 100), in: area) == right)
  }

  @Test(
    "a point outside every zone finds none",
    arguments: [(99.0, 100.0), (1100.0, 100.0), (200.0, 29.0), (200.0, 830.0)])
  func findsNothingOutside(x: Double, y: Double) {
    #expect(layout.zone(at: ScreenPoint(x: x, y: y), in: area) == nil)
  }

  @Test("of two zones of the same size the one with the lower number is found")
  func prefersTheLowerNumber() throws {
    let twin = Zone(bounds: left.bounds)
    let layout = try Layout(name: "Twins", zones: [left, twin])

    #expect(layout.zone(at: ScreenPoint(x: 200, y: 100), in: area) == left)
  }
}
