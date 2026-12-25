import Testing
import ZoneModel

@Suite("Where a divider can be taken hold of")
struct DividerHandleTests {
  private let left: ScreenRect
  private let right: ScreenRect

  init() throws {
    left = try ScreenRect(x: 0, y: 30, width: 500, height: 900)
    right = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
  }

  @Test("the handle runs along the whole line, centered on it")
  func runsAlongTheLine() throws {
    let divider = try #require(Divider.all(among: ["left": left, "right": right]).first)

    let handle = divider.handle(at: ScreenPoint(x: 496, y: 400), thickness: 10)

    #expect(try handle == ScreenRect(x: 495, y: 30, width: 10, height: 900))
  }

  @Test(
    "a point beside the line or past its ends has no handle",
    arguments: [(494.0, 400.0), (505, 400), (500, 29), (500, 930)])
  func hasNoHandleElsewhere(x: Double, y: Double) throws {
    let divider = try #require(Divider.all(among: ["left": left, "right": right]).first)

    #expect(divider.handle(at: ScreenPoint(x: x, y: y), thickness: 10) == nil)
  }

  @Test("with a gap between the windows the handle is in the middle of it")
  func liesInTheMiddleOfAGap() throws {
    let top = try ScreenRect(x: 0, y: 30, width: 500, height: 400)
    let bottom = try ScreenRect(x: 0, y: 450, width: 500, height: 480)
    let divider = try #require(Divider.all(among: ["top": top, "bottom": bottom]).first)

    let handle = divider.handle(at: ScreenPoint(x: 100, y: 440), thickness: 10)

    #expect(try handle == ScreenRect(x: 0, y: 435, width: 500, height: 10))
  }

  @Test("it reaches only as far as both sides do, and over the gap between stacked windows")
  func reachesAsFarAsBothSides() throws {
    let divider = try #require(
      Divider.all(among: [
        "left": left,
        "first": try ScreenRect(x: 500, y: 100, width: 500, height: 200),
        "second": try ScreenRect(x: 500, y: 340, width: 500, height: 200),
        "third": try ScreenRect(x: 500, y: 581, width: 500, height: 200),
      ]).first { $0.axis == .vertical })

    let handle = divider.handle(at: ScreenPoint(x: 500, y: 320), thickness: 10)

    #expect(try handle == ScreenRect(x: 495, y: 100, width: 10, height: 440))
    #expect(divider.handle(at: ScreenPoint(x: 500, y: 560), thickness: 10) == nil)
  }

  @Test("a window over the line cuts it, and the handle is the part under the pointer")
  func isCutByWindowsOverTheLine() throws {
    let divider = try #require(Divider.all(among: ["left": left, "right": right]).first)
    let covers = [
      try ScreenRect(x: 300, y: 100, width: 400, height: 200),
      try ScreenRect(x: 504, y: 700, width: 400, height: 100),
      try ScreenRect(x: 505, y: 400, width: 400, height: 100),
    ]

    let between = divider.handle(at: ScreenPoint(x: 500, y: 450), thickness: 10, covers: covers)
    let above = divider.handle(at: ScreenPoint(x: 500, y: 50), thickness: 10, covers: covers)
    let covered = divider.handle(at: ScreenPoint(x: 500, y: 200), thickness: 10, covers: covers)

    #expect(try between == ScreenRect(x: 495, y: 300, width: 10, height: 400))
    #expect(try above == ScreenRect(x: 495, y: 30, width: 10, height: 70))
    #expect(covered == nil)
  }

  @Test(
    "where several windows of one side end apart, any of them may be the one that shows",
    arguments: [
      (474.0, 400.0, false), (475, 400, true), (485, 400, true), (494, 400, true),
      (495, 400, false), (480, 971, false),
    ])
  func mayLieAtAnyPair(x: Double, y: Double, isExpected: Bool) throws {
    let places = Divider.possibleHandles(
      among: [
        "left": try ScreenRect(x: 0, y: 30, width: 480, height: 900),
        "wide": try ScreenRect(x: 480, y: 30, width: 520, height: 900),
        "narrow": right,
      ], thickness: 10)

    #expect(places.contains { $0.contains(ScreenPoint(x: x, y: y)) } == isExpected)
  }

  @Test("a handle that runs over the gap between stacked windows is a possible one there too")
  func mayLieBetweenStackedWindows() throws {
    let rects = [
      "left": left,
      "first": try ScreenRect(x: 500, y: 100, width: 500, height: 200),
      "second": try ScreenRect(x: 500, y: 340, width: 500, height: 200),
    ]

    let places = Divider.possibleHandles(among: rects, thickness: 10)

    // To the left of the level line between the two, which is a possible handle as well.
    #expect(places.contains { $0.contains(ScreenPoint(x: 497, y: 320)) })
  }
}
