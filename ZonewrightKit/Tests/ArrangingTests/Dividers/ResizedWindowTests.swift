import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Windows resized with a divider")
@MainActor
struct ResizedWindowTests {
  @Test("dragged away, a window still gets the free size it had before it was snapped")
  func getsItsFreeSizeBack() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)

    // The middle window is now 400 wide at (600, 30). A quarter of the way along, 10 down.
    try await bench.dragWindow(from: ScreenPoint(x: 700, y: 40), to: ScreenPoint(x: 800, y: 200))

    // A quarter of 800 is 200.
    let expected = try ScreenRect(x: 600, y: 190, width: 800, height: 600)
    try await bench.waitUntil { await bench.frames()[1] == expected }
  }

  @Test("so does one picked up before it has come to rest")
  func getsItsFreeSizeBackAtOnce() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { await bench.frames()[0].width == 600 }
    bench.arranger.releaseDivider()

    try await bench.dragWindow(from: ScreenPoint(x: 700, y: 40), to: ScreenPoint(x: 800, y: 200))

    let expected = try ScreenRect(x: 600, y: 190, width: 800, height: 600)
    try await bench.waitUntil { await bench.frames()[1] == expected }
    #expect(await bench.frames()[0].width == 600)
  }

  @Test("restore last gives a window its free frame")
  func canBeRestored() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)

    #expect(await bench.frames()[0] == bench.freeFrame)
  }

  @Test("moving a window to a zone uses the zone as it is saved")
  func usesTheSavedZone() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)

    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)

    #expect(try await bench.frames()[0] == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("reset puts them back to their zones, however many lines were dragged")
  func resetsToTheZones() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    let zones = await bench.frames()
    try await bench.dragDivider(from: 500, to: 600)
    try await bench.dragDivider(from: 1000, to: 1100)
    try await bench.dragDivider(from: 600, to: 420)

    #expect(await bench.arranger.perform(.resetZoneSizes) == .done)

    #expect(await bench.frames() == zones)
  }

  @Test("a window put back by a reset can still be restored to its free frame")
  func keepsTheFreeFrameInAReset() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)
    _ = await bench.arranger.perform(.resetZoneSizes)

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)

    #expect(await bench.frames()[0] == bench.freeFrame)
  }

  @Test("reset leaves alone what no divider changed, or what a hand has moved since")
  func resetsOnlyResizedWindows() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    #expect(
      await bench.arranger.perform(.resetZoneSizes) == .nothingToDo(.noResizedWindow))
    try await bench.dragDivider(from: 500, to: 600)
    let chosen = try ScreenRect(x: 40, y: 60, width: 300, height: 300)
    bench.desktop.move(bench.left, to: chosen)

    #expect(await bench.arranger.perform(.resetZoneSizes) == .done)

    #expect(
      try await bench.frames() == [
        chosen, ScreenRect(x: 500, y: 30, width: 500, height: 900),
        ScreenRect(x: 1000, y: 30, width: 500, height: 900),
      ])
    #expect(
      await bench.arranger.perform(.resetZoneSizes) == .nothingToDo(.noResizedWindow))
  }

  @Test("a line dragged back to where it was leaves nothing to reset")
  func countsAsUntouchedWhenDraggedBack() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)
    try await bench.dragDivider(from: 600, to: 500)

    #expect(
      await bench.arranger.perform(.resetZoneSizes) == .nothingToDo(.noResizedWindow))
  }

  @Test("reset says which windows did not go back")
  func reportsWhatDidNotGoBack() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)
    bench.desktop.stopResponding(DividerBench.apps[1])

    #expect(await bench.arranger.perform(.resetZoneSizes) == .refused(.windowRefused))
    #expect(await bench.frames()[0].width == 500)
  }

  @Test("without access reset asks for it")
  func resetNeedsAccess() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)
    bench.desktop.setAccess(.none)

    #expect(await bench.arranger.perform(.resetZoneSizes) == .needsAccess([]))
  }
}
