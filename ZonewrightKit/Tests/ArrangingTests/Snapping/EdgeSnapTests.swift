import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The bench's main display reaches from (0, 0) to (1500, 1000). The left one is beside its left edge
/// down to 800.
@Suite("Snap at the edges of a display with no key held")
@MainActor
struct EdgeSnapTests {
  private func drop(
    at x: Double, _ y: Double, on bench: DragBench, after rest: Duration = .milliseconds(400)
  ) async throws {
    try await bench.pickUpWindow()
    try await bench.drag(700, 400)
    try await bench.drag(x, y)
    bench.clock.advance(by: rest)
    try await bench.release(x, y)
  }

  @Test("a corner gives a quarter less the gap and margin")
  func cornersGiveQuarters() async throws {
    let bench = try DragBench()
    bench.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
    try await bench.start()

    try await drop(at: 1499, 60, on: bench)

    try await bench.waitForFrame(try ScreenRect(x: 755, y: 50, width: 725, height: 425))
    try await bench.waitForDrop()
    #expect(bench.outcomes == [.done])
  }

  private nonisolated static let places: [(point: [Double], expected: [Double])] = [
    ([1499.0, 500], [750.0, 30, 750, 900]), ([700, 999], [0, 480, 1500, 450]),
    ([700, 0], [0, 30, 1500, 900]), ([700, 20], [0, 30, 1500, 900]),
    ([60, 0], [0, 30, 750, 450]), ([1450, 0], [750, 30, 750, 450]),
    ([1499, 920], [750, 480, 750, 450]), ([60, 999], [0, 480, 750, 450]),
    ([-1200, 400], [-1200, 0, 600, 800]), ([-600, 0], [-1200, 0, 1200, 800]),
    ([2, 400], [0, 30, 750, 900]), ([-2, 400], [-600, 0, 600, 800]),
  ]

  @Test(
    "each edge gives its half, the top fills the display, and each corner gives its quarter",
    arguments: places)
  func edgesGiveParts(point: [Double], expected: [Double]) async throws {
    let bench = try DragBench()
    try await bench.start()

    try await drop(at: point[0], point[1], on: bench)

    try await bench.waitForFrame(try ScreenRect(expected))
  }

  @Test("once the pointer rests, the pane shows the target without any zones, with one tick")
  func showsTheTarget() async throws {
    let bench = try DragBench()
    var ticks = 0
    bench.arranger.onNewTarget = { ticks += 1 }
    try await bench.start()

    try await bench.pickUpWindow()
    try await bench.drag(700, 400)
    try await bench.drag(1499, 500)
    #expect(bench.shownDisplays.isEmpty)
    bench.clock.advance(by: .milliseconds(100))

    try await bench.waitUntil { bench.shownDisplays == [bench.main.id] }
    let overlay = try #require(bench.arranger.overlays.first { $0.isShown })
    #expect(!overlay.showsZones)
    #expect(overlay.targets.isEmpty)
    #expect(overlay.targetFrame == (try ScreenRect(x: 750, y: 30, width: 750, height: 900)))
    #expect(ticks == 1)

    try await bench.drag(1499, 940)
    #expect(
      bench.arranger.overlays.first(where: \.isShown)?.targetFrame
        == (try ScreenRect(x: 750, y: 480, width: 750, height: 450)))
    #expect(ticks == 2)

    try await bench.drag(1300, 940)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.release(1300, 940)
    try await bench.waitForAnyDrop()
    #expect(bench.outcomes.isEmpty)
  }

  @Test("the pane shows where the window lands with a gap, and the zones still touch")
  func showsTheGap() async throws {
    let bench = try DragBench()
    bench.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(700, 400, holding: .shift)

    let overlay = try #require(bench.arranger.overlays.first { $0.display == bench.main.id })
    #expect(overlay.showsZones)
    #expect(overlay.targetFrame == (try ScreenRect(x: 510, y: 50, width: 480, height: 860)))
    #expect(
      try overlay.zones.map(\.frame) == [
        ScreenRect(x: 0, y: 30, width: 500, height: 900),
        ScreenRect(x: 500, y: 30, width: 500, height: 900),
        ScreenRect(x: 1000, y: 30, width: 500, height: 900),
      ])
  }

  @Test("a window on its way to another display does not snap at the edge between them")
  func passesToAnotherDisplay() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    // As slow as 100 points a second across the edge.
    for x in stride(from: 40.0, through: -40, by: -5) {
      try await bench.drag(x, 400)
      #expect(bench.shownDisplays.isEmpty)
    }
    try await bench.release(-40, 400)

    try await bench.waitForAnyDrop()
    #expect(bench.outcomes.isEmpty)
  }

  @Test("the pointer has to rest longer at an edge between displays than at an outer one")
  func restsLongerBetweenDisplays() async throws {
    let between = try DragBench()
    try await between.start()
    try await drop(at: 2, 400, on: between, after: .milliseconds(200))
    let outer = try DragBench()
    try await outer.start()
    try await drop(at: 1499, 400, on: outer, after: .milliseconds(200))

    try await outer.waitForFrame(try ScreenRect(x: 750, y: 30, width: 750, height: 900))
    try await between.waitForAnyDrop()
    #expect(between.outcomes.isEmpty)
  }

  @Test("a rest at the edge of one display does not count on the display beside it")
  func restsAnewOnAnotherDisplay() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400)
    try await bench.drag(2, 400)
    bench.clock.advance(by: .milliseconds(400))
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id] }

    // Less than a hand at rest moves, but over the edge.
    try await bench.drag(-2, 400)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.release(-2, 400)

    try await bench.waitForAnyDrop()
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a window let go at an edge without a rest stays where it is")
  func needsARest() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await drop(at: 1499, 400, on: bench, after: .zero)

    try await bench.waitForAnyDrop()
    #expect(bench.outcomes.isEmpty)
  }

  @Test("sliding along an edge is no rest")
  func slidingIsNoRest() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    for step in 0...15 {
      try await bench.drag(400 + 50 * Double(step), 0)
      #expect(bench.shownDisplays.isEmpty)
    }
  }

  @Test("any key held keeps edges out of it, and the snap key goes on giving zones")
  func keysTurnItOff() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400)

    try await bench.drag(1499, 400, holding: .option)
    bench.clock.advance(by: .seconds(1))
    try await bench.drag(1499, 401, holding: .option)
    #expect(bench.shownDisplays.isEmpty)

    try await bench.drag(1499, 400, holding: .shift)
    bench.clock.advance(by: .seconds(1))
    try await bench.release(1499, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 1000, y: 30, width: 500, height: 900))
  }

  @Test("nothing snaps at an edge when that is off, or after Escape")
  func canBeTurnedOff() async throws {
    let off = try DragBench()
    off.arranger.snapSettings.snapsAtEdges = false
    try await off.start()
    try await drop(at: 1499, 400, on: off)

    let cancelled = try DragBench()
    try await cancelled.start()
    try await cancelled.pickUpWindow()
    try await cancelled.drag(1499, 400)
    cancelled.clock.advance(by: .seconds(1))
    try await cancelled.drag(1499, 401)
    #expect(cancelled.shownDisplays == [cancelled.main.id])
    try await cancelled.pressEscape()
    #expect(cancelled.shownDisplays.isEmpty)
    try await cancelled.release(1499, 401)

    try await cancelled.waitForAnyDrop()
    #expect(off.outcomes.isEmpty)
    #expect(cancelled.outcomes.isEmpty)
  }

  @Test("an edge where the window was picked up counts only after the pointer has left it")
  func ignoresTheEdgeItBeganAt() async throws {
    let bench = try DragBench()
    bench.desktop.move(bench.window, to: try ScreenRect(x: 900, y: 100, width: 800, height: 600))
    try await bench.start()

    try await bench.press(1497, 110)
    try await bench.drag(1497, 130)
    try await bench.drag(1497, 300)
    bench.clock.advance(by: .seconds(1))
    try await bench.drag(1497, 301)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(1300, 300)
    try await bench.drag(1497, 300)
    bench.clock.advance(by: .seconds(1))
    try await bench.release(1497, 300)

    try await bench.waitForFrame(try ScreenRect(x: 750, y: 30, width: 750, height: 900))
  }

  @Test("a window whose app reports no motion snaps when it was held by its title bar")
  func worksWithoutMotion() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110)
    try await bench.drag(1499, 400)
    bench.clock.advance(by: .seconds(1))
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id] }
    try await bench.release(1499, 400)

    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 750, y: 30, width: 750, height: 900))
  }

  @Test("selecting text up to an edge shows and moves nothing")
  func ignoresOtherDrags() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 400)
    try await bench.drag(1499, 400)
    bench.clock.advance(by: .seconds(1))
    try await bench.drag(1499, 401)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.release(1499, 401)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a window dragged away from an edge gets the size back it had before")
  func unsnapsFromAnEdge() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await drop(at: 1499, 400, on: bench)
    try await bench.waitForFrame(try ScreenRect(x: 750, y: 30, width: 750, height: 900))
    try await bench.waitForDrop()

    try await bench.press(900, 40)
    try await bench.drag(800, 200)
    try await bench.release(800, 200)

    // Held a fifth along, which is 160 of 800 points, and 10 down.
    try await bench.waitForFrame(try ScreenRect(x: 640, y: 190, width: 800, height: 600))
  }
}
