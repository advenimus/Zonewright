import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Drag a divider between windows of slow apps")
@MainActor
struct DividerSlowAppTests {
  private let editor = DividerBench.apps[0]
  private let browser = DividerBench.apps[1]

  @Test("an app is asked one thing at a time, and last of all for where the line ended up")
  func asksOneThingAtATime() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.holdUp(browser)

    try await bench.grabDivider(from: 500, to: 510)
    try await bench.waitUntil { bench.desktop.resizes.count == 1 }
    for x in stride(from: 520.0, through: 700, by: 10) {
      bench.arranger.dragDivider(to: ScreenPoint(x: x, y: 400))
      await Task.yield()
    }
    bench.arranger.releaseDivider()
    #expect(bench.arranger.dividerHandle?.frame.x == 695)
    bench.desktop.letGoOn(browser)
    await bench.waitForRest()

    #expect(bench.desktop.mostResizesAtOnce == 1)
    let asked = bench.desktop.resizes.filter { $0.window == bench.middle }.map(\.frame.x)
    #expect(asked == [510, 700])
    #expect(try await bench.frames()[0] == ScreenRect(x: 0, y: 30, width: 700, height: 900))
    #expect(try await bench.frames()[1] == ScreenRect(x: 700, y: 30, width: 300, height: 900))
  }

  @Test("two windows of one app take turns, so both keep up with the pointer")
  func takesTurnsWithinAnApp() async throws {
    let bench = try DividerBench(apps: [editor, editor, browser])
    try await bench.snapAll()

    try await bench.grabDivider(from: 500, to: 510)
    for x in stride(from: 520.0, through: 700, by: 10) {
      bench.arranger.dragDivider(to: ScreenPoint(x: x, y: 400))
      try await Task.sleep(for: .milliseconds(1))
    }
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(bench.desktop.mostResizesAtOnce == 1)
    #expect(bench.desktop.resizes.filter { $0.window == bench.left }.count > 2)
    #expect(try await bench.frames()[0] == ScreenRect(x: 0, y: 30, width: 700, height: 900))
    #expect(try await bench.frames()[1] == ScreenRect(x: 700, y: 30, width: 300, height: 900))
  }

  @Test("a window makes room without waiting for the slow one that will take it")
  func shrinksWithoutWaiting() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.holdUp(editor)

    try await bench.grabDivider(from: 500, to: 600)

    let shrunk = try ScreenRect(x: 600, y: 30, width: 400, height: 900)
    try await bench.waitUntil { await bench.frames()[1] == shrunk }
    bench.arranger.dragDivider(to: ScreenPoint(x: 650, y: 400))
    try await bench.waitUntil { await bench.frames()[1].x == 650 }
    #expect(await bench.frames()[0].width == 500)
    bench.desktop.letGoOn(editor)
    bench.arranger.releaseDivider()
    await bench.waitForRest()
    #expect(await bench.frames()[0].width == 650)
  }

  @Test("a window waits to grow until the slow one beside it has made room")
  func neverGrowsOverANeighbour() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.holdUp(browser)

    try await bench.grabDivider(from: 500, to: 600)
    try await Task.sleep(for: .milliseconds(50))
    #expect(await bench.frames()[0].width == 500)
    bench.desktop.letGoOn(browser)

    try await bench.waitUntil { await bench.frames()[0].width == 600 }
    bench.arranger.releaseDivider()
  }

  @Test(
    "a window does not come back while the slow one across the line may still grow into its place",
    arguments: [(slow: 0, end: 600.0), (slow: 1, end: 400)])
  func waitsForAWindowThatMayStillGrow(slow: Int, end: Double) async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    let app = DividerBench.apps[slow]
    bench.desktop.holdUp(app)
    try await bench.grabDivider(from: 500, to: end)
    // The other one makes room, 400 wide, and only then is the slow one asked to grow.
    try await bench.waitUntil { await bench.frames()[1 - slow].width == 400 }
    try await bench.waitUntil { bench.desktop.resizes.contains { $0.frame.width == 600 } }

    bench.arranger.dragDivider(to: ScreenPoint(x: 500, y: 400))
    try await Task.sleep(for: .milliseconds(50))
    bench.desktop.letGoOn(app)
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    for frames in bench.desktop.framesAfterResizes {
      let (left, middle) = try (
        #require(frames[bench.left]), #require(frames[bench.middle])
      )
      #expect(left.overlap(with: middle) == 0)
    }
    #expect(await bench.frames().map(\.x) == [0, 500, 1000])
    #expect(await bench.frames().map(\.width) == [500, 500, 500])
  }

  @Test("whichever way the line goes, the windows never lie over each other on the way")
  func neverOverlapsOnTheWay() async throws {
    let bench = try DividerBench(sizing: [
      0: .atLeast(width: 220, height: 300), 1: .atLeast(width: 310, height: 300),
    ])
    try await bench.snapAll()

    try await bench.grabDivider(from: 500, to: 520)
    // Where a window stops, the hand rests long enough for its smallest size to be learned.
    let hand = [
      (640.0, 5), (450, 5), (610, 5), (900, 350), (400, 5), (650, 5), (100, 350), (330, 5),
      (900, 5), (100, 5), (500, 5),
    ]
    for (x, pause) in hand {
      bench.arranger.dragDivider(to: ScreenPoint(x: x, y: 400))
      try await Task.sleep(for: .milliseconds(pause))
    }
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(bench.desktop.framesAfterResizes.count > 15)
    for frames in bench.desktop.framesAfterResizes {
      let all = [bench.left, bench.middle, bench.right].compactMap { frames[$0] }
      #expect(all[0].overlap(with: all[1]) == 0)
      #expect(all[1].overlap(with: all[2]) == 0)
      #expect(all[0].x == 0)
      #expect(all[2].x == 1000)
    }
    #expect(await bench.frames().map(\.width) == [500, 500, 500])
  }

  @Test(
    "a window that is resized only after its app has answered still ends up at the line",
    arguments: [0, 1])
  func waitsForLateWindows(late: Int) async throws {
    let bench = try DividerBench(quirks: [late: .resizesLate])
    try await bench.snapAll()

    try await bench.dragDivider(from: 500, to: 600)
    #expect(try await bench.frames()[1] == ScreenRect(x: 600, y: 30, width: 400, height: 900))
    #expect(await bench.frames()[0].width == 600)

    // Being late was not taken for its smallest size.
    try await bench.dragDivider(from: 600, to: 700)
    #expect(try await bench.frames()[1] == ScreenRect(x: 700, y: 30, width: 300, height: 900))
    #expect(await bench.frames()[0].width == 700)
  }

  @Test("a window that grows back to its smallest size after the drag pushes the other one back")
  func makesRoomForAWindowThatGrowsBack() async throws {
    let bench = try DividerBench(
      sizing: [1: .atLeast(width: 400, height: 300)], quirks: [1: .correctsSizeLate])
    try await bench.snapAll()

    try await bench.dragDivider(from: 500, to: 800)

    #expect(
      try await bench.frames() == [
        ScreenRect(x: 0, y: 30, width: 600, height: 900),
        ScreenRect(x: 600, y: 30, width: 400, height: 900),
        ScreenRect(x: 1000, y: 30, width: 500, height: 900),
      ])
  }
}
