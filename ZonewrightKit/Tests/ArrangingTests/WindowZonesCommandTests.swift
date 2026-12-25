import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Zones from the windows on a display")
@MainActor
struct WindowZonesCommandTests {
  private let main: Display
  private let side: Display

  init() throws {
    main = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1200, height: 830),
      usableArea: try ScreenRect(x: 0, y: 30, width: 1200, height: 800), currentSpace: nil)
    side = Display(
      id: DisplayID(rawValue: "side"),
      bounds: try ScreenRect(x: 1200, y: 0, width: 800, height: 600),
      usableArea: try ScreenRect(x: 1200, y: 0, width: 800, height: 600), currentSpace: nil)
  }

  private func window(
    _ id: UInt32, _ x: Double, _ y: Double, _ width: Double, _ height: Double,
    kind: SimulatedWindow.Kind = .ordinary
  ) throws -> SimulatedWindow {
    SimulatedWindow(
      id: WindowID(rawValue: id), app: AppID(rawValue: "com.example.editor"),
      frame: try ScreenRect(x: x, y: y, width: width, height: height), kind: kind)
  }

  private func arranger(_ windows: [SimulatedWindow]) -> (Arranger, SimulatedDesktop) {
    let desktop = SimulatedDesktop(
      access: .none, displays: [main, side], windows: windows, focusedWindow: nil)
    return (Arranger(desktop: desktop, library: makeLibrary(Layout.starting)), desktop)
  }

  @Test("are those of the windows on that display alone, even without access")
  func takesTheWindowsOfOneDisplay() async throws {
    let (arranger, _) = arranger([
      try window(1, 0, 30, 800, 800), try window(2, 800, 30, 400, 800),
      try window(3, 1200, 0, 800, 600),
    ])

    let zones = try await arranger.zonesFromWindows(on: main.id)

    #expect(
      try zones.map { $0.frame(in: main.usableArea) } == [
        ScreenRect(x: 0, y: 30, width: 800, height: 800),
        ScreenRect(x: 800, y: 30, width: 400, height: 800),
      ])
  }

  @Test("leave out a window taken off screen, and a floating panel")
  func leavesOutWhatIsNotAWindowOnScreen() async throws {
    let (arranger, desktop) = arranger([
      try window(1, 100, 100, 300, 300, kind: .panel), try window(2, 0, 30, 600, 800),
      try window(3, 600, 30, 600, 800),
    ])
    desktop.hide(WindowID(rawValue: 3))

    let zones = try await arranger.zonesFromWindows(on: main.id)

    #expect(
      try zones.map { $0.frame(in: main.usableArea) } == [
        ScreenRect(x: 0, y: 30, width: 600, height: 800)
      ])
  }

  @Test("are refused with a reason when the display has no window or is gone")
  func saysWhyThereAreNone() async throws {
    let (arranger, _) = arranger([try window(1, 0, 30, 600, 800)])

    await #expect(throws: WindowZonesError.noWindows) {
      try await arranger.zonesFromWindows(on: side.id)
    }
    await #expect(throws: WindowZonesError.noDisplay) {
      try await arranger.zonesFromWindows(on: DisplayID(rawValue: "unplugged"))
    }
  }
}
