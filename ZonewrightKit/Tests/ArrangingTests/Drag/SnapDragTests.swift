import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Observation
import Testing
import ZoneModel

@Suite("Drag a window with the snap key held")
@MainActor
struct SnapDragTests {
  @Test("the zones show, the one under the pointer is the target, and the window lands in it")
  func snapsToTheHoveredZone() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 110)
    try await bench.drag(320, 130, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)

    let overlay = try #require(bench.arranger.overlays.first { $0.display == bench.main.id })
    #expect(overlay.isShown)
    #expect(overlay.area == bench.main.usableArea)
    #expect(overlay.zones.map(\.id) == bench.zones)
    #expect(
      try overlay.zones.map(\.frame) == [
        ScreenRect(x: 0, y: 30, width: 500, height: 900),
        ScreenRect(x: 500, y: 30, width: 500, height: 900),
        ScreenRect(x: 1000, y: 30, width: 500, height: 900),
      ])
    #expect(overlay.targets == [bench.zones[1]])

    try await bench.release(700, 400, holding: .shift)

    #expect(bench.shownDisplays.isEmpty)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("with Control as the snap key held from the start, the window stays, and still lands")
  func snapsWithControlHeldFromTheStart() async throws {
    let bench = try DragBench()
    bench.arranger.snapSettings.snapKey = .control
    try await bench.start()

    try await bench.press(300, 110, holding: .control)
    for _ in 1...6 { try await bench.drag(700, 400, holding: .control) }

    try await bench.waitUntil { bench.targets == [bench.zones[1]] }
    #expect(await bench.frame() == bench.startFrame)
    try await bench.release(700, 400, holding: .control)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("each display shows the zones of its own layout, and the window lands in one of them")
  func usesTheLayoutOfEachDisplay() async throws {
    let bench = try DragBench()
    let library = bench.arranger.library
    try library.add(Layout.halves)
    try library.add(Layout.mainAndSidebar)
    try library.assign(Layout.halves.id, to: bench.main.id)
    try library.assign(Layout.mainAndSidebar.id, to: bench.left.id)
    try await bench.start()

    try await bench.pickUpWindow()
    try await bench.drag(1100, 400, holding: .shift)

    let main = try #require(bench.arranger.overlays.first { $0.display == bench.main.id })
    let left = try #require(bench.arranger.overlays.first { $0.display == bench.left.id })
    #expect(main.zones.map(\.id) == Layout.halves.zones.map(\.id))
    #expect(left.zones.map(\.id) == Layout.mainAndSidebar.zones.map(\.id))
    #expect(bench.targets == [Layout.halves.zones[1].id])
    try await bench.release(1100, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 750, y: 30, width: 750, height: 900))
  }

  @Test("moves inside one zone give the overlay nothing to redraw, and the next zone does")
  func changesOnlyWithTheTarget() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(600, 400, holding: .shift)
    var redraws = 0
    withObservationTracking {
      _ = bench.arranger.overlays
    } onChange: {
      MainActor.assumeIsolated { redraws += 1 }
    }

    for step in 1...30 { try await bench.drag(600 + 10 * Double(step), 400, holding: .shift) }
    #expect(redraws == 0)
    try await bench.drag(1100, 400, holding: .shift)

    #expect(redraws == 1)
  }

  @Test("a tick is due with each new target, and never while it stays the same or there is none")
  func ticksWithEachNewTarget() async throws {
    let bench = try DragBench()
    var ticks = 0
    bench.arranger.onNewTarget = { ticks += 1 }
    try await bench.start()

    // Zones on show without a target, as the menu bar takes the top 30 points.
    try await bench.pickUpWindow()
    try await bench.drag(700, 20, holding: .shift)
    #expect(ticks == 0)
    try await bench.drag(700, 400, holding: .shift)
    #expect(ticks == 1)
    for step in 1...10 { try await bench.drag(700 + 10 * Double(step), 400, holding: .shift) }
    #expect(ticks == 1)
    try await bench.drag(1100, 400, holding: .shift)
    #expect(ticks == 2)
    // The third zone of the same layout, on the other display.
    try await bench.drag(-100, 400, holding: .shift)
    #expect(ticks == 3)
    try await bench.drag(-100, 400)
    #expect(ticks == 3)
    try await bench.drag(-100, 400, holding: .shift)
    #expect(ticks == 4)
    try await bench.release(-100, 400, holding: .shift)

    try await bench.waitForDrop()
    #expect(ticks == 4)
  }
}
