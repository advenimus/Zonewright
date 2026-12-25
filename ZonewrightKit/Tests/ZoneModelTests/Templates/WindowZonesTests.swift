import Testing
import ZoneModel

@Suite("Zones from windows")
struct WindowZonesTests {
  /// A display 1000 wide whose usable area starts below a menu bar, so usable points run from y 25
  /// to 825.
  private let area: ScreenRect

  init() throws {
    area = try ScreenRect(x: 0, y: 25, width: 1000, height: 800)
  }

  private func window(_ x: Double, _ y: Double, _ width: Double, _ height: Double) throws
    -> ScreenRect
  {
    try ScreenRect(x: x, y: y, width: width, height: height)
  }

  /// Where the zones made from these windows, front to back, would put a window on the display.
  private func zones(_ windows: [ScreenRect]) throws -> [ScreenRect] {
    try Zone.fromWindows(windows, on: area).map { $0.frame(in: area) }
  }

  @Test("each window becomes a zone where it is, read left to right and then top to bottom")
  func makesAZoneOfEachWindow() throws {
    let left = try window(0, 25, 600, 800)
    let topRight = try window(600, 25, 400, 400)
    let bottomRight = try window(600, 425, 400, 400)

    #expect(try zones([bottomRight, topRight, left]) == [left, topRight, bottomRight])
  }

  @Test("windows side by side are read left to right even when their tops differ")
  func readsARowLeftToRight() throws {
    let left = try window(0, 125, 300, 600)
    let middle = try window(350, 25, 300, 600)
    let right = try window(700, 75, 300, 600)

    #expect(try zones([middle, right, left]) == [left, middle, right])
  }

  @Test("a window too small to be worth a zone is left out")
  func ignoresTinyWindows() throws {
    let large = try window(0, 25, 500, 800)
    let narrow = try window(600, 25, 199, 800)
    let short = try window(600, 500, 400, 149)
    let smallest = try window(700, 100, 200, 150)

    #expect(try zones([narrow, short, smallest, large]) == [large, smallest])
  }

  @Test("only the part of a window on the display counts")
  func clipsToTheDisplay() throws {
    let overTheEdges = try window(-100, 0, 600, 900)

    #expect(try zones([overTheEdges]) == [window(0, 25, 500, 800)])
  }

  @Test("a window mostly on another display is left out")
  func ignoresWindowsElsewhere() throws {
    let here = try window(100, 100, 400, 400)
    let beside = try window(1000, 100, 600, 400)
    let mostlyBeside = try window(700, 500, 700, 300)
    let halfHere = try window(700, 500, 600, 300)

    #expect(try zones([beside, mostlyBeside, here]) == [here])
    #expect(try zones([halfHere]) == [window(700, 500, 300, 300)])
  }

  @Test("a window with under a tenth of it showing is left out, and one showing more is kept")
  func ignoresCoveredWindows() throws {
    let front = try window(0, 25, 500, 800)
    // 500 of its 540 points of width are covered, which leaves 7 percent showing.
    let barelyShowing = try window(0, 25, 540, 800)
    // 500 of its 560 points are covered, which leaves 11 percent.
    let showing = try window(0, 25, 560, 800)

    #expect(try zones([front, barelyShowing]) == [front])
    #expect(try zones([front, showing]) == [front, showing])
  }

  @Test("windows in front cover one together, however small they are themselves")
  func addsUpWhatCoversAWindow() throws {
    let leftStrip = try window(100, 100, 190, 400)
    let rightStrip = try window(290, 100, 190, 400)
    let behind = try window(100, 100, 380, 400)
    let other = try window(600, 100, 300, 400)

    #expect(try zones([leftStrip, rightStrip, behind, other]) == [other])
  }

  @Test("a window in front of another is never covered by it")
  func keepsTheFrontWindow() throws {
    let small = try window(100, 100, 300, 300)
    let large = try window(0, 25, 1000, 800)

    #expect(try zones([small, large]) == [large, small])
  }

  @Test("edges that nearly meet are drawn to one line halfway between them")
  func joinsNearEdges() throws {
    // A gap of 16 points between the first two, and an overlap of 20 between the last two.
    let first = try window(0, 25, 292, 800)
    let second = try window(308, 25, 362, 800)
    let third = try window(650, 25, 350, 800)

    #expect(
      try zones([first, second, third]) == [
        window(0, 25, 300, 800), window(300, 25, 360, 800), window(660, 25, 340, 800),
      ])
  }

  @Test("edges near the edge of the display are drawn to it")
  func joinsDisplayEdges() throws {
    let inset = try window(8, 33, 980, 784)

    #expect(try zones([inset]) == [area])
  }

  @Test("edges further apart than that stay where they are")
  func keepsWideGaps() throws {
    let left = try window(30, 55, 440, 740)
    let right = try window(500, 55, 470, 740)

    #expect(try zones([left, right]) == [left, right])
  }

  @Test("windows that come to the same zone make it once")
  func makesAZoneOnce() throws {
    let front = try window(400, 300, 200, 150)
    let behind = try window(420, 320, 200, 150)

    #expect(try zones([front, behind]) == [window(410, 310, 200, 150)])
  }

  @Test("only the nine windows nearest the front are used")
  func stopsAtNine() throws {
    let wide = try ScreenRect(x: 0, y: 0, width: 3000, height: 1000)
    let row = try (0..<10).map { try window(Double($0) * 300, 100, 260, 500) }
    // The one at the left is at the back.
    let frontToBack = Array(row.reversed())

    let frames = try Zone.fromWindows(frontToBack, on: wide).map { $0.frame(in: wide) }

    #expect(frames == Array(row.dropFirst()))
  }

  @Test(
    "windows that touch are moved apart by the gap and nothing else",
    arguments: [
      (gap: 0.0, left: 500.0, right: 500.0), (25, 488, 513), (30, 485, 515), (40, 480, 520),
    ])
  func joinsTouchingWindows(gap: Double, left: Double, right: Double) throws {
    let spaced = SpacedArea(area, spacing: Spacing(gap: gap, margin: 0))
    let windows = [try window(0, 25, 500, 800), try window(500, 25, 500, 800)]

    let frames = try spaced.zones(fromWindows: windows).map(spaced.frame)

    #expect(try frames == [window(0, 25, left, 800), window(right, 25, 1000 - right, 800)])
  }

  @Test("with a gap, windows that touch and windows that keep it share one line")
  func joinsTouchingAndSpacedWindows() throws {
    let spaced = SpacedArea(area, spacing: Spacing(gap: 40, margin: 0))
    let windows = [
      try window(0, 25, 500, 380), try window(500, 25, 500, 380),
      try window(0, 445, 480, 380), try window(520, 445, 480, 380),
    ]

    let frames = try spaced.zones(fromWindows: windows).map(spaced.frame)

    #expect(
      try frames == [
        window(0, 25, 480, 380), window(520, 25, 480, 380),
        window(0, 445, 480, 380), window(520, 445, 480, 380),
      ])
  }

  @Test("a gap does not draw together windows that overlap by more, or that start apart")
  func keepsOverlapsWithAGap() throws {
    let spaced = SpacedArea(area, spacing: Spacing(gap: 40, margin: 0))
    let overlapping = [try window(0, 25, 530, 800), try window(500, 25, 500, 800)]
    let startingApart = [try window(100, 125, 400, 300), try window(140, 165, 400, 300)]

    #expect(try spaced.zones(fromWindows: overlapping).map(spaced.frame) == overlapping)
    #expect(try spaced.zones(fromWindows: startingApart).map(spaced.frame) == startingApart)
  }

  @Test("with no window worth a zone it says so")
  func saysWhenThereIsNothing() throws {
    let tiny = try window(100, 100, 100, 100)
    let elsewhere = try window(2000, 100, 500, 500)

    #expect(throws: WindowZonesError.noWindows) { try zones([]) }
    #expect(throws: WindowZonesError.noWindows) { try zones([tiny, elsewhere]) }
  }
}
