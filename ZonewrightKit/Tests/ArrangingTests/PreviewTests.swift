import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Previewing a layout on a display")
@MainActor
struct PreviewTests {
  private let long = Duration.seconds(60)

  private func bench() throws -> DragBench {
    let bench = try DragBench()
    try bench.arranger.library.add(Layout.halves)
    return bench
  }

  private func preview(_ bench: DragBench, for duration: Duration) async -> Outcome {
    await bench.arranger.preview(Layout.halves.id, on: bench.main.id, for: duration)
  }

  private func shownZones(_ bench: DragBench) -> [ZoneID] {
    bench.arranger.overlays.filter { $0.isShown && $0.display == bench.main.id }
      .flatMap(\.zones).map(\.id)
  }

  @Test("the zones of the layout show on that display only, with no target and nothing moved")
  func showsTheLayout() async throws {
    let bench = try bench()

    #expect(await preview(bench, for: long) == .done)

    #expect(bench.shownDisplays == [bench.main.id])
    #expect(shownZones(bench) == Layout.halves.zones.map(\.id))
    #expect(bench.targets.isEmpty)
    let shown = try #require(bench.arranger.overlays.first { $0.isShown })
    #expect(shown.area == bench.main.usableArea)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("it goes away after a moment")
  func ends() async throws {
    let bench = try bench()

    _ = await preview(bench, for: .milliseconds(20))

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
  }

  @Test("a second preview starts the moment over")
  func startsOver() async throws {
    let bench = try bench()
    _ = await preview(bench, for: .milliseconds(30))

    _ = await preview(bench, for: long)
    try await Task.sleep(for: .milliseconds(80))

    #expect(bench.shownDisplays == [bench.main.id])
  }

  @Test("a change to the layout shows while it is previewed")
  func followsEdits() async throws {
    let bench = try bench()
    _ = await preview(bench, for: long)

    let split = try #require(
      Layout.halves.splittingZone(Layout.halves.zones[0].id, .topAndBottom, rules: EditRules()))
    try bench.arranger.library.update(split)

    #expect(shownZones(bench) == split.zones.map(\.id))
  }

  @Test("deleting the layout ends its preview")
  func endsWithTheLayout() async throws {
    let bench = try bench()
    _ = await preview(bench, for: long)

    try bench.arranger.library.delete(Layout.halves.id)

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a drag takes over, can be cancelled with Escape, and no preview comes back after it")
  func givesWayToADrag() async throws {
    let bench = try bench()
    try await bench.start()
    _ = await preview(bench, for: long)

    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    // The drag shows the display's own layout, not the previewed one.
    #expect(shownZones(bench) == bench.zones)
    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
    #expect(bench.desktop.escapeListeners == 1)
    try await bench.pressEscape()
    #expect(bench.shownDisplays.isEmpty)
    try await bench.release(700, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a layout or a display that is not there shows nothing")
  func reportsWhatIsMissing() async throws {
    let bench = try bench()

    #expect(
      await bench.arranger.preview(LayoutID(), on: bench.main.id, for: long)
        == .nothingToDo(.noSuchLayout))
    #expect(
      await bench.arranger.preview(
        Layout.halves.id, on: DisplayID(rawValue: "unplugged"), for: long)
        == .nothingToDo(.noSuchDisplay))

    #expect(bench.arranger.overlays.isEmpty)
  }
}
