import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Show a divider")
@MainActor
struct DividerHoverTests {
  @Test("resting the pointer on the line between two snapped windows shows its handle")
  func showsTheHandle() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    #expect(bench.arranger.dividerHandle == nil)

    let handle = try await bench.rest(at: 502, 400)

    #expect(try handle.frame == ScreenRect(x: 495, y: 30, width: 10, height: 900))
    #expect(handle.axis == .vertical)
    #expect(!handle.isDragged)
  }

  @Test("the handle goes as soon as the pointer leaves it")
  func hidesTheHandle() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 400)

    bench.move(500, 500)
    try await bench.waitForAnyHandle()
    #expect(bench.arranger.dividerHandle != nil)
    bench.move(506, 500)

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
  }

  @Test("a pointer that only crosses the line, or rests beside it, shows nothing")
  func ignoresCrossing() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()

    bench.move(500, 400)
    try await Task.sleep(for: .milliseconds(20))
    bench.move(530, 400)

    try await bench.waitForAnyHandle()
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("a pointer that goes on to a window of Zonewright shows nothing")
  func ignoresOwnWindow() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()

    bench.move(500, 400)
    try await Task.sleep(for: .milliseconds(20))
    bench.desktop.movePointerOntoOwnWindow(at: ScreenPoint(x: 700, y: 400))

    try await bench.waitForAnyHandle()
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("windows that were moved by hand since they were snapped have no divider")
  func ignoresMovedWindows() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.move(bench.left, to: try ScreenRect(x: 0, y: 40, width: 500, height: 890))

    bench.move(500, 400)

    try await bench.waitForAnyHandle()
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("a window over the line leaves a handle only on the parts it does not cover")
  func leavesOutCoveredParts() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try bench.openWindowOverTheLine()

    bench.move(500, 200)
    try await bench.waitForAnyHandle()
    #expect(bench.arranger.dividerHandle == nil)

    let handle = try await bench.rest(at: 500, 600)
    #expect(try handle.frame == ScreenRect(x: 495, y: 400, width: 10, height: 530))
  }

  @Test("windows that meet where two displays touch have no divider, as each keeps to its own")
  func ignoresTheEdgeBetweenDisplays() async throws {
    let bench = try DividerBench()
    let second = Display(
      id: DisplayID(rawValue: "second"),
      bounds: try ScreenRect(x: 1500, y: 0, width: 1500, height: 1000),
      usableArea: try ScreenRect(x: 1500, y: 30, width: 1500, height: 900), currentSpace: nil)
    bench.desktop.connect([bench.main, second])
    try await bench.snapAll()
    _ = await bench.arranger.perform(.snap(bench.left, [bench.zones[0]], second.id))
    #expect(await bench.frames()[0].x == 1500)

    bench.move(1498, 400)
    try await bench.waitForAnyHandle()
    #expect(bench.arranger.dividerHandle == nil)

    let handle = try await bench.rest(at: 1000, 400)
    #expect(handle.frame.x == 995)
  }

  @Test("a window that comes over the line hides the handle, though the pointer rests")
  func hidesUnderANewWindow() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 200)

    try bench.openWindowOverTheLine()

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
  }

  @Test("a window behind those at the line does not hide the handle")
  func ignoresWindowsBehind() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try bench.openWindowOverTheLine()
    // Behind both, but in front of another window in the left zone.
    let buried = WindowID(rawValue: 5)
    bench.desktop.open([
      SimulatedWindow(id: buried, app: DividerBench.apps[0], frame: bench.freeFrame)
    ])
    _ = await bench.arranger.perform(.snap(buried, [bench.zones[0]], bench.main.id))
    for window in [bench.over, bench.left, bench.middle] { bench.desktop.raise(window) }

    let handle = try await bench.rest(at: 500, 200)

    #expect(try handle.frame == ScreenRect(x: 495, y: 30, width: 10, height: 900))
  }

  @Test("a resized window that was minimized does not keep the one in its zone from its divider")
  func ignoresMinimizedWindows() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 480)
    bench.move(700, 400)
    bench.desktop.hide(bench.middle)
    let next = try await bench.snapAnotherWindowIntoTheMiddle()
    #expect(await bench.desktop.frame(of: next)?.x == 500)

    // The windows end at 480 and begin at 500.
    let handle = try await bench.rest(at: 492, 400)

    #expect(try handle.frame == ScreenRect(x: 485, y: 30, width: 10, height: 900))
  }

  @Test("where two windows in a zone end apart, the handle is at the one in front")
  func followsTheWindowInFront() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.dragDivider(from: 500, to: 480)
    bench.move(700, 400)
    _ = try await bench.snapAnotherWindowIntoTheMiddle()

    // The left window ends at 480. The one in front begins at 500, the resized one at 480.
    let atFront = try await bench.rest(at: 492, 400)
    #expect(try atFront.frame == ScreenRect(x: 485, y: 30, width: 10, height: 900))

    bench.move(700, 400)
    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
    bench.desktop.raise(bench.middle)
    let atResized = try await bench.rest(at: 478, 400)
    #expect(try atResized.frame == ScreenRect(x: 475, y: 30, width: 10, height: 900))
  }

  @Test("with the windows off screen, as in a full-screen Space, there is no handle")
  func ignoresHiddenWindows() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 200)

    bench.desktop.hide(bench.middle)

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
  }

  @Test("pressing the button anywhere else hides the handle")
  func hidesOnAPress() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 200)

    bench.desktop.press(at: ScreenPoint(x: 800, y: 40))

    try await bench.waitUntil { bench.arranger.dividerHandle == nil }
  }

  @Test("the pointer is followed only while two windows are snapped and Zonewright may move them")
  func followsThePointerOnlyWhenNeeded() async throws {
    let bench = try DividerBench()
    try await bench.start()
    _ = await bench.arranger.perform(.snap(bench.left, [bench.zones[0]], bench.main.id))
    #expect(bench.desktop.pointerReaders == 0)

    _ = await bench.arranger.perform(.snap(bench.middle, [bench.zones[1]], bench.main.id))
    #expect(bench.desktop.pointerReaders == 1)
    _ = try await bench.rest(at: 500, 200)

    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.desktop.pointerReaders == 0 }
    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("with its windows closed the pointer is left alone once another app comes forward")
  func stopsFollowingThePointerForClosedWindows() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()

    bench.desktop.close(bench.left)
    bench.desktop.close(bench.middle)
    bench.desktop.activateApp()

    try await bench.waitUntil { bench.desktop.pointerReaders == 0 }
  }

  @Test("resting where a divider was finds the closed windows, though macOS told of nothing")
  func noticesClosedWindowsAtTheLine() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    bench.desktop.close(bench.left)
    bench.desktop.close(bench.middle)

    bench.move(500, 400)

    try await bench.waitUntil { bench.desktop.pointerReaders == 0 }
  }

  @Test("with dividers turned off no handle shows and the pointer is not followed")
  func followsTheSetting() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 200)

    bench.arranger.snapSettings.showsDividers = false

    #expect(bench.arranger.dividerHandle == nil)
    try await bench.waitUntil { bench.desktop.pointerReaders == 0 }

    bench.arranger.snapSettings.showsDividers = true
    try await bench.waitUntil { bench.desktop.pointerReaders == 1 }
    _ = try await bench.rest(at: 500, 200)
  }

  @Test("told that the pointer left the handle for one of Zonewright's own windows, it hides it")
  func hidesWhenThePointerLeaves() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    _ = try await bench.rest(at: 500, 200)

    bench.arranger.leaveDivider()

    #expect(bench.arranger.dividerHandle == nil)
  }

  @Test("a pointer that runs ahead of the line while it is dragged does not end the drag")
  func outlivesLeavingInADrag() async throws {
    let bench = try DividerBench()
    try await bench.snapAll()
    try await bench.grabDivider(from: 500, to: 600)

    bench.arranger.leaveDivider()
    bench.arranger.releaseDivider()
    await bench.waitForRest()

    #expect(await bench.frames()[0].width == 600)
  }
}
