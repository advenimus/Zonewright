import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("A window dragged by any part, with the snapping settings and the palette")
@MainActor
struct GrabAndEdgesTests {
  private static let chord: ModifierKeys = [.control, .option]

  @Test("held at an edge with only the keys that grab, it snaps to its half with gap and margin")
  func snapsAtAnEdge() async throws {
    let bench = try await DragBench.withGrabs()
    bench.arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: Self.chord)
    try await bench.drag(1499, 500, holding: Self.chord)
    bench.clock.advance(by: .milliseconds(400))
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id] }
    try await bench.release(1499, 500, holding: Self.chord)

    try await bench.waitForFrame(try ScreenRect(x: 755, y: 50, width: 725, height: 860))
    try await bench.waitForDrop()
    #expect(bench.outcomes == [.done])
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame()?.width == 800)
  }

  @Test("at an edge with the snap key held as well, the zones count and the edge does not")
  func prefersZonesWithTheSnapKey() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: Self.chord)
    try await bench.drag(1499, 500, holding: Self.chord.union(.shift))
    bench.clock.advance(by: .milliseconds(400))
    try await bench.release(1499, 500, holding: Self.chord.union(.shift))

    try await bench.waitForFrame(try ScreenRect(x: 1000, y: 30, width: 500, height: 900))
  }

  @Test("it can be grabbed with a snap key down that was chosen since")
  func usesTheChosenSnapKey() async throws {
    let bench = try await DragBench.withGrabs()
    bench.arranger.snapSettings.snapKey = .command

    try await bench.press(300, 400, holding: Self.chord.union(.command))
    try await bench.drag(700, 400, holding: Self.chord.union(.command))

    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400, holding: Self.chord.union(.command))
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("grabbing a window closes the palette, as any press outside it does")
  func closesThePalette() async throws {
    let bench = try await DragBench.withGrabs()
    #expect(await bench.arranger.perform(.showPalette) == .done)

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(320, 400, holding: Self.chord)

    #expect(bench.arranger.palette == nil)
    try await bench.release(320, 400, holding: Self.chord)
  }
}
