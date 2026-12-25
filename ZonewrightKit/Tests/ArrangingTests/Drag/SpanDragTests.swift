import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Span zones with the span key held")
@MainActor
struct SpanDragTests {
  @Test("two touched zones give their union")
  func coversTwoTouchedZones() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(200, 400, holding: [.shift, .control])
    try await bench.drag(700, 400, holding: [.shift, .control])
    try await bench.release(700, 400, holding: [.shift, .control])

    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 1000, height: 900))
  }

  @Test("zones touched while the app is slow to say what was pressed are all spanned")
  func spansWhileTheAppAnswers() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()
    let (mayAnswer, answer) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.beforeNextTitleAreaAnswer { for await _ in mayAnswer {} }
    let keys: ModifierKeys = [.shift, .control]
    try await bench.press(300, 110, holding: keys)
    try await bench.drag(200, 400, holding: keys)
    bench.clock.advance(by: .seconds(3))

    // The app is asked with this move, and the next one reaches the last zone before it answers.
    try await bench.drag(210, 400, holding: keys)
    try await bench.drag(1200, 400, holding: keys)
    answer.finish()

    try await bench.waitUntil { bench.targets == [bench.zones[0], bench.zones[2]] }
    try await bench.release(1200, 400, holding: keys)
    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 0, y: 30, width: 1500, height: 900))
  }

  @Test("zones that are not neighbours are covered with all that lies between them")
  func coversZonesApart() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(200, 400, holding: [.shift, .control])
    // Over the menu bar, so that the middle zone is not touched.
    try await bench.drag(700, 10, holding: [.shift, .control])
    try await bench.drag(1200, 400, holding: [.shift, .control])
    #expect(bench.targets == [bench.zones[0], bench.zones[2]])
    // What the overlay's pane stretches over.
    let pane = try ScreenRect(x: 0, y: 30, width: 1500, height: 900)
    #expect(bench.arranger.overlays.map(\.targetFrame) == [pane, nil])
    try await bench.release(1200, 400, holding: [.shift, .control])

    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 1500, height: 900))
  }

  @Test("where the pointer is in no zone the span stays as it is, and can be let go there")
  func keepsTheSpanOutsideEveryZone() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: [.shift, .control])
    try await bench.drag(700, 400, holding: [.shift, .control])

    try await bench.drag(700, 10, holding: [.shift, .control])
    #expect(bench.targets == [bench.zones[0], bench.zones[1]])
    try await bench.release(700, 10, holding: [.shift, .control])

    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 1000, height: 900))
  }

  @Test(
    "a span ends on another display, even over its menu bar or Dock, where there is no zone",
    arguments: [10.0, 960])
  func endsOverAnotherDisplaysMenuBarOrDock(y: Double) async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(-600, 400, holding: [.shift, .control])
    #expect(bench.targets == [bench.zones[1]])

    try await bench.drag(700, y, holding: [.shift, .control])
    #expect(bench.targets.isEmpty)
    try await bench.release(700, y, holding: [.shift, .control])

    try await bench.waitForAnyDrop()
    // Where it was let go, 200 along it and 10 below its top.
    #expect(try await bench.frame() == ScreenRect(x: 500, y: y - 10, width: 800, height: 600))
  }

  @Test("letting go of the span key goes back to the zone under the pointer, and starts over")
  func goesBackToOneZone() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: [.shift, .control])
    try await bench.drag(700, 400, holding: [.shift, .control])

    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.targets == [bench.zones[1]])
    try await bench.drag(700, 400, holding: [.shift, .control])
    try await bench.drag(1200, 400, holding: [.shift, .control])
    #expect(bench.targets == [bench.zones[1], bench.zones[2]])
    try await bench.release(1200, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 1000, y: 30, width: 500, height: 900))
  }

  @Test("the span begins where the pointer is when the span key goes down, not where it was")
  func beginsWhereTheSpanKeyGoesDown() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: .shift)

    try await bench.drag(700, 400, holding: [.shift, .control])

    #expect(bench.targets == [bench.zones[1]])
  }

  @Test("letting go of the snap key forgets the span")
  func forgetsTheSpanWithoutTheSnapKey() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: [.shift, .control])

    try await bench.drag(700, 400, holding: .control)
    #expect(bench.targets.isEmpty)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(1200, 400, holding: [.shift, .control])

    #expect(bench.targets == [bench.zones[2]])
  }

  @Test("on another display the span starts over, even where there is no zone yet")
  func startsOverOnAnotherDisplay() async throws {
    // Two zones with a gap between them, over the left and right thirds.
    let first = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 0.3, height: 1))
    let second = Zone(bounds: try FractionalRect(x: 0.7, y: 0, width: 0.3, height: 1))
    let bench = try DragBench(layout: Layout(name: "Apart", zones: [first, second]))
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(100, 400, holding: [.shift, .control])
    try await bench.drag(1200, 400, holding: [.shift, .control])
    #expect(bench.targets == [first.id, second.id])

    try await bench.drag(-600, 400, holding: [.shift, .control])
    #expect(bench.targets.isEmpty)
    try await bench.drag(-100, 400, holding: [.shift, .control])
    #expect(bench.arranger.overlays.map(\.targets) == [[], [second.id]])
    try await bench.release(-100, 400, holding: [.shift, .control])

    // The right three tenths of the left display, which begins at -1200 and is 1200 wide.
    try await bench.waitForFrame(try ScreenRect(x: -360, y: 0, width: 360, height: 800))
  }

  private nonisolated static let snapKeys: [(key: DragKey, held: ModifierKeys)] = [
    (.shift, .shift), (.control, .control), (.option, .option), (.command, .command),
    (.function, .function),
  ]

  @Test("each key a person can choose shows the zones, and no other key does", arguments: snapKeys)
  func takesEachKey(key: DragKey, held: ModifierKeys) async throws {
    let bench = try DragBench()
    bench.arranger.snapSettings.snapKey = key
    try await bench.start()
    try await bench.pickUpWindow()

    for other in Self.snapKeys.map(\.held) where other != held {
      try await bench.drag(700, 400, holding: other)
      #expect(bench.shownDisplays.isEmpty)
    }
    try await bench.drag(700, 400, holding: held)

    #expect(bench.targets == [bench.zones[1]])
  }

  @Test("the snap key and the span key can be any two, and count from the next drag")
  func takesOtherKeys() async throws {
    let bench = try DragBench()
    try await bench.start()
    bench.arranger.snapSettings.snapKey = .option
    bench.arranger.snapSettings.spanKey = .command
    try await bench.pickUpWindow()

    try await bench.drag(200, 400, holding: [.shift, .control])
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(200, 400, holding: [.option, .control])
    bench.arranger.snapSettings = SnapSettings()
    try await bench.drag(700, 400, holding: [.option, .control])
    #expect(bench.targets == [bench.zones[1]])
    try await bench.drag(700, 400, holding: [.option, .command])
    try await bench.drag(1200, 400, holding: [.option, .command])
    #expect(bench.targets == [bench.zones[1], bench.zones[2]])
    try await bench.release(1200, 400, holding: [.option, .command])

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 1000, height: 900))
  }

  @Test("the span key may be held before the button goes down")
  func countsASpanKeyHeldFromThePress() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 110, holding: [.shift, .control])
    try await bench.drag(320, 130, holding: [.shift, .control])
    try await bench.drag(700, 400, holding: [.shift, .control])
    #expect(bench.targets == [bench.zones[0], bench.zones[1]])
    try await bench.release(700, 400, holding: [.shift, .control])

    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 1000, height: 900))
  }

  @Test("a tick is due when a zone joins the span, not when the pointer goes back over it")
  func ticksAsZonesJoin() async throws {
    let bench = try DragBench()
    var ticks = 0
    bench.arranger.onNewTarget = { ticks += 1 }
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: .shift)

    try await bench.drag(200, 400, holding: [.shift, .control])
    #expect(ticks == 1)
    try await bench.drag(700, 400, holding: [.shift, .control])
    #expect(ticks == 2)
    try await bench.drag(200, 400, holding: [.shift, .control])
    #expect(ticks == 2)
  }
}
