import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The windows start in three columns, 500 wide, and have the first line dragged from 500 to 600.
@Suite("Layouts changed while windows are in their zones")
@MainActor
struct ChangedLayoutTests {
  /// Gives the zones of the layout in use other widths, as the editor does.
  private func edit(_ bench: DividerBench, widths: [Double]) throws {
    let layout = Layout.threeColumns
    var x = 0.0
    var zones: [Zone] = []
    for (zone, width) in zip(layout.zones, widths) {
      zones.append(
        Zone(id: zone.id, bounds: try FractionalRect(x: x, y: 0, width: width, height: 1)))
      x += width
    }
    try bench.arranger.library.update(Layout(id: layout.id, name: layout.name, zones: zones))
  }

  private func benchWithDividedWindows() async throws -> DividerBench {
    let bench = try DividerBench()
    try bench.arranger.library.add(Layout.halves)
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)
    return bench
  }

  @Test("an edit moves nothing, and reset then puts windows in the zones as they are now")
  func resetsToTheEditedZones() async throws {
    let bench = try await benchWithDividedWindows()
    let before = await bench.frames()

    try edit(bench, widths: [0.5, 0.2, 0.3])
    #expect(await bench.frames() == before)

    #expect(await bench.arranger.perform(.resetZoneSizes) == .done)
    #expect(await bench.frames().map(\.x) == [0, 750, 1050])
    #expect(await bench.frames().map(\.width) == [750, 300, 450])
    #expect(
      await bench.arranger.perform(.resetZoneSizes) == .nothingToDo(.noResizedWindow))
  }

  @Test("an edit while a line is dragged leaves the drag alone, and counts from the next reset")
  func keepsADividerDragGoing() async throws {
    let bench = try await benchWithDividedWindows()
    try await bench.grabDivider(from: 600, to: 650)
    try await bench.waitUntil { await bench.frames()[0].width == 650 }

    try edit(bench, widths: [0.5, 0.2, 0.3])
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(await bench.frames().map(\.width) == [700, 300, 500])
    #expect(await bench.arranger.perform(.resetZoneSizes) == .done)
    #expect(await bench.frames().map(\.width) == [750, 300, 450])
  }

  @Test("under another layout reset leaves the windows alone, and back in their own it works again")
  func resetsOnlyInTheirOwnLayout() async throws {
    let bench = try await benchWithDividedWindows()
    let divided = await bench.frames()
    _ = await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id))

    #expect(
      await bench.arranger.perform(.resetZoneSizes) == .nothingToDo(.noResizedWindow))
    #expect(await bench.frames() == divided)

    _ = await bench.arranger.perform(.switchLayout(Layout.threeColumns.id, bench.main.id))
    #expect(await bench.arranger.perform(.resetZoneSizes) == .done)
    #expect(await bench.frames().map(\.width) == [500, 500, 500])
  }

  @Test("a line can still be dragged after another layout is chosen")
  func dragsALineUnderAnotherLayout() async throws {
    let bench = try await benchWithDividedWindows()
    _ = await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id))

    try await bench.dragDivider(from: 600, to: 700)

    #expect(await bench.frames().map(\.width) == [700, 300, 500])
  }

  @Test("a window is still in its zone after an edit, whatever other zones it now covers")
  func stepsFromTheEditedZone() async throws {
    let bench = try await benchWithDividedWindows()
    try edit(bench, widths: [0.15, 0.15, 0.7])
    bench.desktop.click(bench.left)

    #expect(await bench.arranger.perform(.step(.right)) == .done)

    #expect(try await bench.frames()[0] == ScreenRect(x: 225, y: 30, width: 225, height: 900))
  }

  @Test("under another layout a window is in the zone it fills there, at its size from the line")
  func stepsFromTheZoneItFills() async throws {
    let bench = try DividerBench()
    try bench.arranger.library.add(Layout.halves)
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 750)
    _ = await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id))
    bench.desktop.click(bench.left)

    #expect(await bench.arranger.perform(.expand(.right)) == .done)

    #expect(try await bench.frames()[0] == ScreenRect(x: 0, y: 30, width: 1500, height: 900))
  }

  @Test("a window keeps its free frame through edits, switches and a reset")
  func keepsTheFreeFrame() async throws {
    let bench = try await benchWithDividedWindows()
    try edit(bench, widths: [0.5, 0.2, 0.3])
    _ = await bench.arranger.perform(.resetZoneSizes)
    _ = await bench.arranger.perform(.switchLayout(Layout.halves.id, bench.main.id))
    bench.desktop.click(bench.left)

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)

    #expect(await bench.frames()[0] == bench.freeFrame)
  }

  @Test("a window dragged out of a zone that an edit changes meanwhile gets its free size back")
  func unsnapsAfterAnEdit() async throws {
    let bench = try await benchWithDividedWindows()
    // A quarter of the way along the middle window, 400 wide at (600, 30), and 10 down.
    bench.desktop.press(at: ScreenPoint(x: 700, y: 40))
    try await bench.waitUntil { bench.desktop.isInputHandled }

    try edit(bench, widths: [0.5, 0.2, 0.3])
    for _ in 0..<2 {
      try await Task.sleep(for: .milliseconds(40))
      bench.desktop.drag(to: ScreenPoint(x: 800, y: 200))
    }

    // A quarter of 800 is 200.
    let expected = try ScreenRect(x: 600, y: 190, width: 800, height: 600)
    try await bench.waitUntil { await bench.frames()[1] == expected }
  }
}
