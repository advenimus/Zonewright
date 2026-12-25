import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// A drag bench whose arranger watches for new windows. New ones open at 300 by 200 points, at (600,
/// 500) on the main display. The window that is there from the start fills no zone.
extension DragBench {
  static let browser = AppID(rawValue: "com.example.browser")
  static let openingPlace = [600.0, 500, 300, 200]

  /// Prepares the library, starts, and waits until new windows are watched for.
  static func withNewWindows(
    layout: Layout = .threeColumns, _ prepare: (DragBench) throws -> Void
  ) async throws -> DragBench {
    let bench = try DragBench(layout: layout)
    try prepare(bench)
    try await bench.start()
    try await bench.waitUntil { bench.desktop.openingListeners == 1 }
    return bench
  }

  /// A rule that places the browser's windows in a zone, counting from 1, of a display.
  func placeBrowser(in zone: Int, on display: Display) throws {
    try arranger.library.save(
      AppRule(app: Self.browser, action: .place(zones[zone - 1], display.id)))
  }

  func fillEmptyZones() throws {
    try arranger.library.setFillsEmptyZones(true, for: arranger.library.layouts[0].id)
  }

  /// Turns the main display to the Space of a full-screen window.
  func showFullScreenSpace() {
    let film = Space(id: SpaceID(rawValue: "film"), isFullScreen: true)
    desktop.connect([
      Display(
        id: main.id, bounds: main.bounds, usableArea: main.usableArea, currentSpace: film.id,
        spaces: [film]), left,
    ])
  }

  @discardableResult
  func openWindow(
    _ number: UInt32, of app: AppID = DragBench.browser, at frame: [Double] = openingPlace,
    kind: SimulatedWindow.Kind = .ordinary, role: SimulatedWindow.Role = .standard,
    quirk: SimulatedWindow.Quirk? = nil, asAppStarts isAppStarting: Bool = false
  ) throws -> WindowID {
    let id = WindowID(rawValue: number)
    desktop.open(
      [
        SimulatedWindow(
          id: id, app: app, frame: try ScreenRect(frame), kind: kind, role: role, quirk: quirk)
      ], asAppStarts: isAppStarting)
    return id
  }

  func waitForFrame(of window: WindowID, _ expected: [Double]) async throws {
    let expected = try ScreenRect(expected)
    for _ in 0..<1200 {
      if await frame(of: window) == expected { return }
      try await Task.sleep(for: .milliseconds(5))
    }
    #expect(await frame(of: window) == expected)
  }

  /// Longer than a new window takes to be placed, for those that should stay where they are.
  func waitForAnyPlacing() async throws {
    try await Task.sleep(for: .milliseconds(500))
  }

  /// Longer than an app counts as starting after its last window, and than placing takes then.
  func waitUntilStarted() async throws {
    try await Task.sleep(for: .milliseconds(2600))
  }
}
