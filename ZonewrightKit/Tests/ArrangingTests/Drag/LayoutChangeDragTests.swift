import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("A layout changes while a window is dragged")
@MainActor
struct LayoutChangeDragTests {
  private func bench() throws -> DragBench {
    let bench = try DragBench()
    try bench.arranger.library.add(Layout.halves)
    return bench
  }

  @Test("the new zones show at once, and the window lands in the one under the pointer")
  func followsTheNewLayout() async throws {
    let bench = try bench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    var ticks = 0
    bench.arranger.onNewTarget = { ticks += 1 }

    #expect(await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id)) == .done)

    let overlay = try #require(bench.arranger.overlays.first { $0.display == bench.main.id })
    #expect(overlay.isShown)
    #expect(overlay.zones.map(\.id) == Layout.halves.zones.map(\.id))
    #expect(overlay.targets == [Layout.halves.zones[0].id])
    #expect(ticks == 1)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 750, height: 900))
  }

  @Test("the pane still shows where the window lands with the gap and margin")
  func keepsTheSpacing() async throws {
    let bench = try bench()
    bench.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    #expect(await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id)) == .done)

    let overlay = try #require(bench.arranger.overlays.first { $0.display == bench.main.id })
    let expected = try ScreenRect(x: 20, y: 50, width: 725, height: 860)
    #expect(overlay.targetFrame == expected)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(expected)
  }

  @Test("a new name changes no zones, so a span goes on")
  func keepsASpanThroughARename() async throws {
    let bench = try bench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: [.shift, .control])
    try await bench.drag(700, 400, holding: [.shift, .control])

    try bench.arranger.library.rename(Layout.threeColumns.id, to: "Thirds")

    #expect(bench.targets == [bench.zones[0], bench.zones[1]])
  }
}
