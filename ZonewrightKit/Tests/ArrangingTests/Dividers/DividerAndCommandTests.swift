import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Dividers among commands and drops that are not confirmed yet")
@MainActor
struct DividerAndCommandTests {
  @Test("a line taken hold of while a window at it is on its way leaves that window to its command")
  func leavesAWindowOnItsWay() async throws {
    let bench = try DividerBench(quirks: [0: .movesLate])
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 400)
    let command = try await snapWithoutSettling(bench, bench.left, into: 2)

    bench.desktop.pressOwnWindow()

    bench.arranger.grabDivider(at: ScreenPoint(x: 500, y: 400))
    bench.arranger.dragDivider(to: ScreenPoint(x: 600, y: 400))
    try await Task.sleep(for: .milliseconds(50))
    bench.desktop.letSettle()

    #expect(await command.value == .done)
    bench.arranger.releaseDivider()
    await bench.waitForRest()
    #expect(await bench.frames().map(\.x) == [1000, 500, 1000])
    #expect(bench.desktop.resizes.isEmpty)
  }

  @Test("no handle shows where a window is about to leave")
  func showsNoHandleForAWindowOnItsWay() async throws {
    let bench = try DividerBench(quirks: [0: .movesLate])
    try await bench.snapAll()
    let command = try await snapWithoutSettling(bench, bench.left, into: 2)

    bench.move(500, 400)
    try await bench.waitForAnyHandle()

    #expect(bench.arranger.dividerHandle == nil)
    bench.desktop.letSettle()
    #expect(await command.value == .done)
  }

  @Test("reset leaves a window alone that the command before it is still moving")
  func resetsNothingOnItsWay() async throws {
    // The line gives the left window the width of the last zone, so on its way there it still looks as
    // the divider left it.
    let layout = try Layout(
      name: "Uneven columns",
      zones: [(0, 0.2), (0.2, 0.4), (0.6, 0.4)].map { x, width in
        Zone(bounds: try FractionalRect(x: x, y: 0, width: width, height: 1))
      })
    let bench = try DividerBench(quirks: [0: .movesLate], layout: layout)
    try await bench.snapAll()
    try await bench.dragDivider(from: 300, to: 600)
    let command = try await snapWithoutSettling(bench, bench.left, into: 2)
    let asked = bench.desktop.placementsAsked.count

    let reset = Task { await bench.arranger.perform(.resetZoneSizes) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count > asked }
    bench.desktop.letSettle()

    #expect(await command.value == .done)
    #expect(await reset.value == .done)
    #expect(await bench.frames().map(\.x) == [900, 300, 900])
    #expect(await bench.frames().map(\.width) == [600, 600, 600])
  }

  @Test("a window dropped in a zone while others come to rest at a line still lands there")
  func dropsAfterTheDivider() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    let browser = DividerBench.apps[1]
    bench.desktop.holdUp(browser)
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { bench.desktop.resizes.count == 1 }
    bench.arranger.releaseDivider()

    let end = ScreenPoint(x: 200, y: 400)
    bench.desktop.press(at: ScreenPoint(x: 1200, y: 40), holding: .shift)
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.drag(to: end, holding: .shift)
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.release(at: end, holding: .shift)
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.letGoOn(browser)

    let zone = try ScreenRect(x: 0, y: 30, width: 500, height: 900)
    try await bench.waitUntil { await bench.frames()[2] == zone }
    #expect(await bench.frames().map(\.width) == [600, 400, 500])
  }

  @Test("a window picked up while its app has yet to resize it still gets its free size back")
  func unsnapsAfterALateResize() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    let browser = DividerBench.apps[1]
    bench.desktop.holdUp(browser)
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { bench.desktop.resizes.count == 1 }
    bench.arranger.releaseDivider()

    // Two fifths of the way along the middle window, 10 down.
    bench.desktop.press(at: ScreenPoint(x: 700, y: 40))
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.letGoOn(browser)
    try await bench.waitUntil { await bench.frames()[1].width == 400 }
    for _ in 0..<2 {
      try await Task.sleep(for: .milliseconds(40))
      bench.desktop.drag(to: ScreenPoint(x: 800, y: 200))
    }

    // Two fifths of 800 is 320.
    let expected = try ScreenRect(x: 480, y: 190, width: 800, height: 600)
    try await bench.waitUntil { await bench.frames()[1] == expected }
  }

  @Test("the smallest size a window showed in quick commands stops the line at once")
  func learnsFromTheCommandThatStands() async throws {
    let bench = try DividerBench(sizing: [1: .atLeast(width: 600, height: 300)])
    try await bench.snapAll()
    let first = try await snapWithoutSettling(bench, bench.middle, into: 0)
    let second = try await snapWithoutSettling(bench, bench.middle, into: 1)
    bench.desktop.letSettle()
    #expect(await first.value == .nothingToDo(.superseded))
    let taken = try ScreenRect(x: 500, y: 30, width: 600, height: 900)
    #expect(await second.value == .adjusted([Placement(window: bench.middle, frame: taken)]))

    try await bench.dragDivider(from: 500, to: 700)

    #expect(bench.desktop.resizes.isEmpty)
    #expect(await bench.frames()[1] == taken)
  }

  /// Returns once the window has been asked, and keeps it from settling.
  private func snapWithoutSettling(
    _ bench: DividerBench, _ window: WindowID, into zone: Int
  ) async throws -> Task<Outcome, Never> {
    bench.desktop.holdSettling()
    let asked = bench.desktop.placementsAsked.count
    let command = Task {
      await bench.arranger.perform(.snap(window, [bench.zones[zone]], bench.main.id))
    }
    try await bench.waitUntil { bench.desktop.placementsAsked.count > asked }
    return command
  }
}

@Suite("Zone actions on windows resized with a divider")
@MainActor
struct DividedZoneActionTests {
  @Test("a window made narrower steps on from the zone it is in")
  func stepsFromItsZone() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 300)
    bench.desktop.click(bench.left)

    #expect(await bench.arranger.perform(.step(.right)) == .done)

    #expect(try await bench.frames()[0] == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("a swap that is refused leaves the sizes from the divider, and reset still undoes them")
  func keepsTheSizesWhenASwapIsRefused() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 600)
    let divided = await bench.frames()
    bench.desktop.stopResponding(DividerBench.apps[1])
    bench.desktop.click(bench.left)

    #expect(await bench.arranger.perform(.swap(.right)) == .refused(.windowRefused))
    #expect(await bench.frames() == divided)

    #expect(await bench.arranger.perform(.resetZoneSizes) == .refused(.windowRefused))
    #expect(await bench.frames().map(\.width) == [500, 400, 500])
  }

  @Test("a window that shaky clicks have shifted a little can still be resized at its line")
  func keepsTheDividerAfterAShakyClick() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.move(bench.left, to: try ScreenRect(x: 2, y: 31, width: 500, height: 900))
    let point = ScreenPoint(x: 200, y: 400)
    bench.desktop.press(at: point)
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.release(at: point)
    try await bench.waitUntil { bench.desktop.isInputHandled }

    try await bench.dragDivider(from: 500, to: 600)

    #expect(try await bench.frames()[0] == ScreenRect(x: 0, y: 30, width: 600, height: 900))
    #expect(await bench.frames()[1].x == 600)
  }
}
