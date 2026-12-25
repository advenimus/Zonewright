import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// Three windows of three apps, each in a column of its own, and a hand that drags the lines between
/// them.
///
/// The usable area is 1500 by 900 points at (0, 30), so the columns are 500 wide and the lines are at
/// 500 and 1000. When free, the windows are 800 by 600 at (100, 100).
@MainActor
final class DividerBench {
  static let apps = ["editor", "browser", "mail"].map { AppID(rawValue: "com.example.\($0)") }

  let left = WindowID(rawValue: 1)
  let middle = WindowID(rawValue: 2)
  let right = WindowID(rawValue: 3)
  let over = WindowID(rawValue: 4)
  let freeFrame: ScreenRect
  let main: Display
  let zones: [ZoneID]
  let desktop: SimulatedDesktop
  let arranger: Arranger
  private var following: Task<Void, Never>?

  init(
    apps: [AppID?] = apps, sizing: [Int: SimulatedWindow.Sizing] = [:],
    quirks: [Int: SimulatedWindow.Quirk] = [:], layout: Layout = .threeColumns
  ) throws {
    let freeFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    self.freeFrame = freeFrame
    main = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 1000),
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
    zones = layout.zones.map(\.id)
    desktop = SimulatedDesktop(
      displays: [main],
      windows: apps.enumerated().map { index, app in
        SimulatedWindow(
          id: WindowID(rawValue: UInt32(index + 1)), app: app, frame: freeFrame,
          sizing: sizing[index] ?? .any, quirk: quirks[index])
      },
      focusedWindow: WindowID(rawValue: 1))
    arranger = Arranger(desktop: desktop, layout: layout)
  }

  deinit { following?.cancel() }

  func start() async throws {
    following = Task { [arranger] in await arranger.followDesktop() }
    try await waitUntil { self.desktop.inputReaders == 1 }
  }

  func stop() {
    following?.cancel()
  }

  /// Follows the desktop with each window in the zone of its number.
  func snapAll() async throws {
    try await start()
    for (window, zone) in zip([left, middle, right], zones) {
      _ = await arranger.perform(.snap(window, [zone], main.id))
    }
    try await waitUntil { self.desktop.pointerReaders == 1 }
  }

  // MARK: The hand

  func move(_ x: Double, _ y: Double) {
    desktop.movePointer(to: ScreenPoint(x: x, y: y))
  }

  func rest(at x: Double, _ y: Double) async throws -> DividerHandle {
    move(x, y)
    try await waitUntil { self.arranger.dividerHandle != nil }
    return try #require(arranger.dividerHandle)
  }

  /// Takes hold of the divider under a point 400 down and moves it to another place.
  func grabDivider(from start: Double, to end: Double) async throws {
    _ = try await rest(at: start, 400)
    desktop.pressOwnWindow()
    arranger.grabDivider(at: ScreenPoint(x: start, y: 400))
    arranger.dragDivider(to: ScreenPoint(x: end, y: 400))
  }

  /// The same, then lets go and waits until the windows have come to rest.
  func dragDivider(from start: Double, to end: Double) async throws {
    try await grabDivider(from: start, to: end)
    arranger.releaseDivider()
    await waitForRest()
  }

  /// Commands wait for a divider to be done, so one that does nothing comes back after it.
  func waitForRest() async {
    _ = await arranger.perform(.showPalette)
  }

  /// Longer than the pointer has to rest for a handle to show, for tests in which none should.
  func waitForAnyHandle() async throws {
    try await Task.sleep(for: .milliseconds(400))
  }

  /// Picks a window up by its title bar and moves it, without letting go.
  func dragWindow(from start: ScreenPoint, to end: ScreenPoint) async throws {
    desktop.press(at: start)
    try await waitUntil { self.desktop.isInputHandled }
    desktop.drag(to: end)
    // As long as the Arranger lets pass between two looks at a dragged window.
    try await Task.sleep(for: .milliseconds(40))
    desktop.drag(to: end)
  }

  /// 400 by 300 at (300, 100), so it covers the first line from 100 to 400.
  func openWindowOverTheLine() throws {
    desktop.open([
      SimulatedWindow(
        id: over, app: AppID(rawValue: "com.example.notes"),
        frame: try ScreenRect(x: 300, y: 100, width: 400, height: 300))
    ])
  }

  /// In front of the others.
  func snapAnotherWindowIntoTheMiddle() async throws -> WindowID {
    let next = WindowID(rawValue: 5)
    desktop.open([
      SimulatedWindow(id: next, app: AppID(rawValue: "com.example.notes"), frame: freeFrame)
    ])
    _ = await arranger.perform(.snap(next, [zones[1]], main.id))
    return next
  }

  // MARK: What can be seen

  func frames() async -> [ScreenRect] {
    let windows = await desktop.snapshot().windows.sorted { $0.id.rawValue < $1.id.rawValue }
    return windows.map(\.frame)
  }

  func waitUntil(_ condition: () async -> Bool) async throws {
    for _ in 0..<2000 {
      if await condition() { return }
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(await condition())
  }
}
