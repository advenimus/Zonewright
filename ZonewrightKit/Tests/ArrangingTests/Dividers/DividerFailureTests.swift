import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Drag a divider when something gets in the way")
@MainActor
struct DividerFailureTests {
  private let editor = DividerBench.apps[0]
  private let browser = DividerBench.apps[1]

  @Test("a window whose app does not answer stops the line, and the other keeps its size")
  func stopsAtARefusingWindow() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    let before = await bench.frames()
    bench.desktop.stopResponding(browser)

    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { bench.arranger.dividerHandle?.frame.x == 495 }
    for x in [700.0, 800, 900] { bench.arranger.dragDivider(to: ScreenPoint(x: x, y: 400)) }
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(await bench.frames() == before)
    #expect(bench.desktop.resizes.count == 1)
  }

  @Test("once its app answers again the window can be resized, as a refusal is no smallest size")
  func forgetsARefusal() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.stopResponding(browser)
    try await bench.dragDivider(from: 500, to: 600)
    bench.desktop.open([
      SimulatedWindow(id: bench.middle, app: browser, frame: await bench.frames()[1])
    ])

    try await bench.dragDivider(from: 500, to: 600)

    #expect(await bench.frames()[0].width == 600)
    #expect(await bench.frames()[1].width == 400)
  }

  @Test("a window that closes ends the drag and leaves the others alone")
  func endsWhenAWindowCloses() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { await bench.frames()[0].width == 600 }
    bench.desktop.close(bench.middle)

    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    bench.arranger.dragDivider(to: ScreenPoint(x: 800, y: 400))
    bench.arranger.releaseDivider()
    await bench.waitForRest()
    #expect(await bench.frames()[0].width == 600)
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("a window that closes just before the line is let go ends the drag too")
  func endsWhenAWindowClosesAtTheEnd() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { await bench.frames()[0].width == 600 }

    bench.desktop.close(bench.middle)
    bench.arranger.releaseDivider()

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    await bench.waitForRest()
    #expect(await bench.frames()[0].width == 600)
  }

  @Test("without access to an app any more the drag ends and Zonewright asks for it")
  func asksForAccess() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    let before = await bench.frames()
    bench.desktop.setAccess(.apps([editor]))

    try await bench.dragDivider(from: 500, to: 600)

    #expect(bench.arranger.accessRequest == .app(browser))
    #expect(await bench.frames() == before)
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("a change of displays ends the drag")
  func endsWhenDisplaysChange() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { await bench.frames()[0].width == 600 }

    bench.desktop.connect([])

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))
    await bench.waitForRest()
    #expect(await bench.frames()[0].width == 600)
  }

  @Test("a change that leaves every display as it was does not end the drag")
  func outlivesOtherDisplayChanges() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)

    bench.desktop.connect([bench.main])
    try await Task.sleep(for: .milliseconds(20))
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(await bench.frames()[0].width == 700)
  }

  @Test("windows moved by a command that was still running are left where it put them")
  func leavesWindowsMovedMeanwhile() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 400)
    let command = Task {
      await bench.arranger.perform(.snap(bench.left, [bench.zones[2]], bench.main.id))
    }
    try await bench.waitUntil { await bench.frames()[0].x == 1000 }
    bench.desktop.pressOwnWindow()
    bench.arranger.grabDivider(at: ScreenPoint(x: 500, y: 400))
    bench.arranger.dragDivider(to: ScreenPoint(x: 600, y: 400))
    _ = await command.value
    await bench.waitForRest()

    #expect(await bench.frames().map(\.x) == [1000, 500, 1000])
    #expect(bench.desktop.resizes.isEmpty)
  }

  @Test("a command given during the drag waits for it and has the last word")
  func letsACommandComeAfterwards() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    let command = Task {
      await bench.arranger.perform(.snap(bench.left, [bench.zones[0]], bench.main.id))
    }
    try await Task.sleep(for: .milliseconds(20))
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))
    bench.arranger.releaseDivider()

    #expect(await command.value == .done)
    #expect(await bench.frames().map(\.width) == [500, 300, 500])
  }

  @Test("taken hold of again before the windows are at rest, the line goes on from there")
  func canBeGrabbedAgain() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    bench.arranger.releaseDivider()

    bench.desktop.pressOwnWindow()
    bench.arranger.grabDivider(at: ScreenPoint(x: 602, y: 400))
    bench.arranger.dragDivider(to: ScreenPoint(x: 652, y: 400))
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(await bench.frames().map(\.width) == [650, 350, 500])
  }

  @Test("a window that is sized in steps stays flush with the line, drag after drag")
  func keepsStepsFromAddingUp() async throws {
    // The left window takes 490 of its 500 points, and 870 of 900.
    let bench = try DividerBench(sizing: [0: .steps(width: 35, height: 30)])
    try await bench.snapAll()

    for x in [560.0, 640, 700] {
      try await bench.dragDivider(from: x == 560 ? 500 : x == 640 ? 560 : 640, to: x)
    }

    #expect(await bench.frames().map(\.x) == [0, 700, 1000])
    // 20 steps of 35.
    #expect(await bench.frames()[0].width == 700)
  }
}
