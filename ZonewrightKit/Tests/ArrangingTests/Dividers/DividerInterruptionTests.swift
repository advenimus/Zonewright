import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Go on to something else before the windows at a divider have come to rest")
@MainActor
struct DividerInterruptionTests {
  private let browser = DividerBench.apps[1]

  @Test("a press on another window hides the handle, and those at the line still get there")
  func finishesAfterAPressElsewhere() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await letGoWhileTheAppIsSlow(bench)

    bench.desktop.press(at: ScreenPoint(x: 1200, y: 400))
    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    bench.desktop.release(at: ScreenPoint(x: 1200, y: 400))
    bench.desktop.letGoOn(browser)
    await bench.waitForRest()

    #expect(await bench.frames().map(\.x) == [0, 700, 1000])
    #expect(await bench.frames().map(\.width) == [700, 300, 500])
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("a click in a window at the line holds them up only while the button is down")
  func finishesAfterAClickInAWindowAtTheLine() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await letGoWhileTheAppIsSlow(bench)

    bench.desktop.press(at: ScreenPoint(x: 900, y: 400))
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.letGoOn(browser)
    try await bench.waitUntil { await bench.frames()[1].x == 510 }
    try await Task.sleep(for: .milliseconds(50))
    #expect(bench.desktop.resizes.count == 1)
    bench.desktop.release(at: ScreenPoint(x: 900, y: 400))
    try await bench.waitUntil { bench.desktop.isInputHandled }
    await bench.waitForRest()

    #expect(await bench.frames().map(\.x) == [0, 700, 1000])
    #expect(await bench.frames().map(\.width) == [700, 300, 500])
  }

  @Test("a window at the line that is dragged away is left to the hand, and so are the others")
  func stopsWhenAWindowAtTheLineIsDragged() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await letGoWhileTheAppIsSlow(bench)

    let end = ScreenPoint(x: 300, y: 240)
    try await bench.dragWindow(from: ScreenPoint(x: 200, y: 40), to: end)
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.release(at: end)
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.letGoOn(browser)
    await bench.waitForRest()

    #expect(bench.desktop.resizes.count == 1)
    #expect(await bench.frames()[1].x == 510)
  }

  @Test("another Space on some display hides the handle, and the windows still get there")
  func finishesAfterASpaceChange() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await letGoWhileTheAppIsSlow(bench)

    bench.desktop.changeSpaces()
    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    bench.desktop.letGoOn(browser)
    await bench.waitForRest()

    #expect(await bench.frames().map(\.width) == [700, 300, 500])
  }

  @Test("another Space ends a drag that is still held")
  func endsAHeldDragOnASpaceChange() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { await bench.frames()[0].width == 600 }

    bench.desktop.changeSpaces()
    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(await bench.frames()[0].width == 600)
  }

  @Test(
    "a release that macOS lost still ends the drag, and commands go on", .timeLimit(.minutes(1)))
  func endsWithoutARelease() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)
    try await bench.waitUntil { await bench.frames()[0].width == 600 }

    bench.desktop.loseRelease()

    let outcome = await bench.arranger.perform(.snap(bench.right, [bench.zones[0]], bench.main.id))
    #expect(outcome == .done)
    #expect(await bench.frames().map(\.width) == [600, 400, 500])
  }

  @Test("a hand that holds the line still for a while keeps hold of it")
  func outlivesAPause() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)

    try await Task.sleep(for: .seconds(1))
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))

    try await bench.waitUntil { await bench.frames()[0].width == 700 }
    bench.desktop.loseRelease()
    bench.arranger.releaseDivider()
    await bench.waitForRest()
  }

  @Test("a click at the line whose release macOS lost holds nothing up", .timeLimit(.minutes(1)))
  func finishesAfterALostClick() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await letGoWhileTheAppIsSlow(bench)
    bench.desktop.press(at: ScreenPoint(x: 900, y: 400))
    try await bench.waitUntil { bench.desktop.isInputHandled }
    bench.desktop.letGoOn(browser)

    bench.desktop.loseRelease()
    await bench.waitForRest()

    #expect(await bench.frames().map(\.width) == [700, 300, 500])
  }

  /// Drags the first line from 500 to 700 in two steps, of which the middle window has yet to answer
  /// the first.
  private func letGoWhileTheAppIsSlow(_ bench: DividerBench) async throws {
    bench.desktop.holdUp(browser)
    try await bench.grabDivider(from: 500, to: 510)
    try await bench.waitUntil { bench.desktop.resizes.count == 1 }
    bench.arranger.dragDivider(to: ScreenPoint(x: 700, y: 400))
    bench.arranger.releaseDivider()
  }
}
