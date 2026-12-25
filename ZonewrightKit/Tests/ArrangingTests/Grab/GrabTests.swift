import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The window is 800 by 600 at (100, 100), and (300, 400) is well inside it.
@Suite("Drag a window by any part")
@MainActor
struct GrabTests {
  private static let chord: ModifierKeys = [.control, .option]

  @Test("a click with the keys held goes to the app as it was, and moves nothing")
  func passesOnAClick() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord)
    #expect(bench.desktop.heardByApps.isEmpty)
    try await bench.release(301, 400, holding: Self.chord)

    #expect(
      bench.desktop.heardByApps == [
        .pointerDown(at: ScreenPoint(x: 300, y: 400), holding: Self.chord),
        .pointerUp(at: ScreenPoint(x: 301, y: 400), holding: Self.chord),
      ])
    #expect(bench.desktop.heldMoves.isEmpty)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a drag with the keys held moves the window along, and its app hears nothing")
  func movesTheWindow() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(350, 420, holding: Self.chord)
    try await bench.waitForFrame(try ScreenRect(x: 150, y: 120, width: 800, height: 600))
    try await bench.drag(400, 500, holding: Self.chord)
    try await bench.release(410, 510, holding: Self.chord)

    try await bench.waitForFrame(try ScreenRect(x: 210, y: 210, width: 800, height: 600))
    #expect(bench.desktop.heardByApps.isEmpty)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("once it is dragged, a window behind another comes to the front and has focus")
  func bringsTheWindowForward() async throws {
    let bench = try await DragBench.withGrabs()
    let front = try bench.openWindowInMiddleZone()
    let shared = ScreenPoint(x: 700, y: 400)

    try await bench.press(200, 400, holding: Self.chord)
    #expect(await bench.desktop.windowHit(at: shared) == front)
    #expect(await bench.desktop.focusedWindow() == front)
    try await bench.drag(250, 400, holding: Self.chord)

    try await bench.waitUntil { await bench.desktop.windowHit(at: shared) == bench.window }
    #expect(await bench.desktop.focusedWindow() == bench.window)
    #expect(bench.desktop.heardByApps.isEmpty)
    try await bench.release(250, 400, holding: Self.chord)
  }

  @Test("letting go of the keys on the way keeps the window moving until the button is up")
  func keepsMovingWithoutTheKeys() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(350, 420, holding: Self.chord)
    try await bench.drag(400, 500)
    try await bench.release(400, 500)

    try await bench.waitForFrame(try ScreenRect(x: 200, y: 200, width: 800, height: 600))
    #expect(bench.desktop.heardByApps.isEmpty)
    try await bench.press(500, 500)
    #expect(bench.desktop.heardByApps.count == 1)
  }

  @Test("with the keys held a press on no window goes on as usual, moved or not")
  func passesOnWhereThereIsNoWindow() async throws {
    let bench = try await DragBench.withGrabs()
    let panel = try bench.openPanel(.panel)

    for start in [ScreenPoint(x: 1200, y: 900), ScreenPoint(x: 500, y: 200)] {
      let before = bench.desktop.heardByApps.count
      try await bench.press(start.x, start.y, holding: Self.chord)
      try await bench.drag(start.x + 1, start.y, holding: Self.chord)
      try await bench.drag(start.x + 50, start.y, holding: Self.chord)
      try await bench.release(start.x + 50, start.y, holding: Self.chord)

      #expect(
        bench.desktop.heardByApps.dropFirst(before) == [
          .pointerDown(at: start, holding: Self.chord),
          .pointerDragged(to: ScreenPoint(x: start.x + 1, y: start.y), holding: Self.chord),
          .pointerDragged(to: ScreenPoint(x: start.x + 50, y: start.y), holding: Self.chord),
          .pointerUp(at: ScreenPoint(x: start.x + 50, y: start.y), holding: Self.chord),
        ])
    }
    #expect(bench.desktop.heldMoves.isEmpty)
    #expect(await bench.frame(of: panel) != nil)
  }

  @Test(
    "other keys leave a press alone, and so does the feature turned off",
    arguments: [
      ModifierKeys(), .control, .shift, [.control, .option, .command],
      [.control, .option, .function],
    ])
  func leavesOtherPressesAlone(keys: ModifierKeys) async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: keys)
    #expect(bench.desktop.heardByApps.count == 1)
    try await bench.release(300, 400, holding: keys)

    bench.arranger.dragChord = nil
    try await bench.press(300, 400, holding: Self.chord)
    #expect(bench.desktop.heardByApps.count == 3)
  }
}

extension DragBench {
  /// Windows can be dragged by any part with Control and Option held.
  static func withGrabs(
    access: SimulatedAccess = .allApps, quirk: SimulatedWindow.Quirk? = nil
  ) async throws -> DragBench {
    let bench = try DragBench(access: access, quirk: quirk)
    bench.arranger.dragChord = .controlOption
    try await bench.start()
    return bench
  }

  /// Opens a window of another app in front, 500 by 900 at (500, 30), and gives it focus.
  func openWindowInMiddleZone() throws -> WindowID {
    let front = WindowID(rawValue: 4)
    desktop.open([
      SimulatedWindow(
        id: front, app: AppID(rawValue: "com.example.other"),
        frame: try ScreenRect(x: 500, y: 30, width: 500, height: 900))
    ])
    desktop.click(front)
    return front
  }
}
