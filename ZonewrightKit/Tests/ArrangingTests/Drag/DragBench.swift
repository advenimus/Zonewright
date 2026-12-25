import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// An arranger that follows a simulated desktop, and a hand that drags windows on it.
///
/// The usable area of the main display is 1500 by 900 points at (0, 30), below its menu bar and above
/// its Dock, which reaches down to 1000. That of the left one is 1200 by 800 at (-1200, 0). Each has
/// three columns. The window is 800 by 600 at (100, 100), and its title bar runs down to 128.
@MainActor
final class DragBench {
  let editor = AppID(rawValue: "com.example.editor")
  let window = WindowID(rawValue: 1)
  let startFrame: ScreenRect
  let main: Display
  let left: Display
  let zones: [ZoneID]
  let clock = TestClock()
  let desktop: SimulatedDesktop
  let arranger: Arranger
  var stepDuration = Duration.milliseconds(50)
  /// What came of each drop so far.
  private(set) var outcomes: [Outcome] = []
  private var following: Task<Void, Never>?

  init(
    access: SimulatedAccess = .allApps, layout: Layout = .threeColumns,
    sizing: SimulatedWindow.Sizing = .any, quirk: SimulatedWindow.Quirk? = nil,
    lateness: Int = 3, snapshotDelay: Duration = .zero
  ) throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    main = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 1000),
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
    left = Display(
      id: DisplayID(rawValue: "left"),
      bounds: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800), currentSpace: nil)
    zones = layout.zones.map(\.id)
    desktop = SimulatedDesktop(
      access: access, displays: [main, left],
      windows: [
        SimulatedWindow(
          id: window, app: editor, frame: startFrame, sizing: sizing, quirk: quirk,
          lateness: lateness)
      ],
      focusedWindow: window, snapshotDelay: snapshotDelay)
    arranger = Arranger(desktop: desktop, layout: layout, now: { [clock] in clock.now })
    arranger.onDrop = { [weak self] in self?.outcomes.append($0) }
  }

  deinit { following?.cancel() }

  func start() async throws {
    following = Task { [arranger] in await arranger.followDesktop() }
    try await waitUntil { self.desktop.inputReaders == 1 }
    try await waitUntil { self.desktop.isInputHandled }
  }

  func stop() {
    following?.cancel()
  }

  // MARK: The hand

  /// Time passes with each step, as it does for a hand.
  func press(_ x: Double, _ y: Double, holding keys: ModifierKeys = []) async throws {
    try await step { self.desktop.press(at: ScreenPoint(x: x, y: y), holding: keys) }
  }

  func drag(_ x: Double, _ y: Double, holding keys: ModifierKeys = []) async throws {
    try await step { self.desktop.drag(to: ScreenPoint(x: x, y: y), holding: keys) }
  }

  func release(_ x: Double, _ y: Double, holding keys: ModifierKeys = []) async throws {
    try await step { self.desktop.release(at: ScreenPoint(x: x, y: y), holding: keys) }
  }

  func pressEscape() async throws {
    try await step { self.desktop.pressEscape() }
  }

  private func step(_ action: () -> Void) async throws {
    clock.advance(by: stepDuration)
    action()
    try await waitUntil { self.desktop.isInputHandled }
  }

  /// Takes the window by its title bar and moves it a little, so that it counts as dragged.
  func pickUpWindow() async throws {
    try await press(300, 110)
    try await drag(320, 130)
  }

  /// Takes the window by its title bar straight to the second zone, too fast for zones to show when
  /// its app reports no motion.
  func dropQuickly() async throws {
    try await press(300, 110, holding: .shift)
    try await drag(700, 400, holding: .shift)
    try await release(700, 400, holding: .shift)
  }

  /// Opens a second window in front, 90 by 60 at (0, 30), and returns its number.
  func openSmallWindow() throws -> WindowID {
    let small = WindowID(rawValue: 2)
    desktop.open([
      SimulatedWindow(
        id: small, app: AppID(rawValue: "com.example.other"),
        frame: try ScreenRect(x: 0, y: 30, width: 90, height: 60))
    ])
    return small
  }

  /// Opens a panel over the window's title bar, 300 by 200 at (400, 100), and returns its number.
  func openPanel(_ kind: SimulatedWindow.Kind) throws -> WindowID {
    let panel = WindowID(rawValue: 3)
    desktop.open([
      SimulatedWindow(
        id: panel, app: AppID(rawValue: "com.example.other"),
        frame: try ScreenRect(x: 400, y: 100, width: 300, height: 200), kind: kind)
    ])
    return panel
  }

  /// Keeps a command of another window running, so that whatever is asked next has to wait its
  /// turn. Returns what lets it finish.
  func holdUpCommands() async throws -> () async -> Void {
    let small = try openSmallWindow()
    let (hasBegun, begun) = AsyncStream.makeStream(of: Void.self)
    let (mayGoOn, goOn) = AsyncStream.makeStream(of: Void.self)
    desktop.afterNextSnapshot {
      begun.finish()
      for await _ in mayGoOn {}
    }
    let slow = Task { [arranger, zones, main] in
      await arranger.perform(.snap(small, [zones[0]], main.id))
    }
    for await _ in hasBegun {}
    return {
      goOn.finish()
      #expect(await slow.value == .done)
    }
  }

  // MARK: What can be seen

  var shownDisplays: [DisplayID] {
    arranger.overlays.filter(\.isShown).map(\.display)
  }

  var targets: Set<ZoneID> {
    arranger.overlays.reduce(into: []) { $0.formUnion($1.targets) }
  }

  func frame(of window: WindowID? = nil) async -> ScreenRect? {
    await desktop.frame(of: window ?? self.window)
  }

  func waitForFrame(_ expected: ScreenRect) async throws {
    for _ in 0..<200 {
      if await frame() == expected { return }
      try await Task.sleep(for: .milliseconds(5))
    }
    #expect(await frame() == expected)
  }

  /// Where the window is once any late move of its own is over.
  func finalFrame() async -> ScreenRect? {
    for _ in 0..<50 { _ = await frame() }
    return await frame()
  }

  /// Reading a window's frame is what lets a late move go on, so tests of those wait with this.
  func waitForDrop() async throws {
    for _ in 0..<1000 where outcomes.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
    try #require(!outcomes.isEmpty)
  }

  /// Long enough for a drop to be placed, for tests in which nothing should be. A window that has
  /// not moved is given a second to do so before it is placed.
  func waitForAnyDrop() async throws {
    try await Task.sleep(for: .milliseconds(1500))
  }

  func waitUntil(_ condition: () async -> Bool) async throws {
    // Long, as a busy Mac takes its time. What comes in time ends it.
    let deadline = ContinuousClock.now + .seconds(20)
    while .now < deadline {
      if await condition() { return }
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(await condition())
  }
}
