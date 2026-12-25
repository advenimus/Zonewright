import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// The usable area of the main display is 1500 by 900 points at (0, 30). The other display is to its
/// right, 1500 by 900 at (1500, 0).
@Suite("Gathering windows")
@MainActor
struct GatherTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let mail = AppID(rawValue: "com.example.mail")
  private let first = WindowID(rawValue: 1)
  private let second = WindowID(rawValue: 2)

  private func makeDesktop(
    _ frames: [[Double]], access: SimulatedAccess = .allApps, quirk: SimulatedWindow.Quirk? = nil
  ) throws -> SimulatedDesktop {
    let apps = [editor, mail]
    return SimulatedDesktop(
      access: access,
      displays: [
        Display(
          id: DisplayID(rawValue: "main"), bounds: try ScreenRect([0, 0, 1500, 1000]),
          usableArea: try ScreenRect([0, 30, 1500, 900]), currentSpace: nil),
        Display(
          id: DisplayID(rawValue: "right"), bounds: try ScreenRect([1500, 0, 1500, 900]),
          usableArea: try ScreenRect([1500, 0, 1500, 900]), currentSpace: nil),
      ],
      windows: try frames.enumerated().map { index, frame in
        SimulatedWindow(
          id: WindowID(rawValue: UInt32(index + 1)), app: apps[index % apps.count],
          frame: try ScreenRect(frame), quirk: quirk)
      },
      focusedWindow: first)
  }

  private func gather(_ desktop: SimulatedDesktop) async -> Outcome {
    await Arranger(desktop: desktop, layout: .threeColumns).perform(.gatherStrays)
  }

  private func frame(of window: WindowID, on desktop: SimulatedDesktop) async -> ScreenRect? {
    await desktop.frame(of: window)
  }

  @Test("brings a window that is off every display onto the nearest one, at its size")
  func bringsBackAnOffScreenWindow() async throws {
    let desktop = try makeDesktop([[4000, 100, 600, 450]])

    #expect(await gather(desktop) == .done)
    #expect(await frame(of: first, on: desktop) == (try ScreenRect([2400, 100, 600, 450])))
  }

  @Test("a window that is brought back keeps the margin, if the display has room")
  func keepsTheMargin() async throws {
    let desktop = try makeDesktop([[4000, 100, 600, 450], [100, 2000, 1490, 400]])
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)

    #expect(await arranger.perform(.gatherStrays) == .done)

    #expect(await frame(of: first, on: desktop) == (try ScreenRect([2380, 100, 600, 450])))
    #expect(await frame(of: second, on: desktop) == (try ScreenRect([10, 510, 1490, 400])))
  }

  @Test("brings back a window that is mostly out of reach, and leaves those that mostly show")
  func bringsBackAWindowMostlyOut() async throws {
    let desktop = try makeDesktop([
      [-500, 100, 600, 400], [-200, 100, 600, 400], [1200, 100, 600, 400],
      [100, 2000, 600, 400],
    ])

    #expect(await gather(desktop) == .done)
    #expect(await frame(of: first, on: desktop) == (try ScreenRect([0, 100, 600, 400])))
    #expect(await frame(of: second, on: desktop) == (try ScreenRect([-200, 100, 600, 400])))
    #expect(
      await frame(of: WindowID(rawValue: 3), on: desktop)
        == (try ScreenRect([1200, 100, 600, 400])))
    #expect(
      await frame(of: WindowID(rawValue: 4), on: desktop)
        == (try ScreenRect([100, 530, 600, 400])))
  }

  @Test("shows a hidden window that is off screen, and leaves one that is on screen hidden")
  func showsHiddenStrays() async throws {
    let desktop = try makeDesktop([[4000, 100, 600, 450], [100, 100, 600, 450]])
    desktop.hide(first)
    desktop.hide(second)

    #expect(await gather(desktop) == .done)

    let shown = await desktop.snapshot().windows
    #expect(shown.map(\.id) == [first])
    #expect(shown.first?.frame == (try ScreenRect([2400, 100, 600, 450])))
  }

  @Test("says there is nothing to gather when every window is in reach")
  func reportsNoStrays() async throws {
    let desktop = try makeDesktop([[100, 100, 600, 450]])

    #expect(await gather(desktop) == .nothingToDo(.noWindows))
  }

  @Test("leaves the windows their apps do not count as theirs")
  func leavesUnseenWindows() async throws {
    let desktop = try makeDesktop([[4000, 100, 600, 450]], quirk: .unlisted)

    #expect(await gather(desktop) == .nothingToDo(.noWindows))
    #expect(await frame(of: first, on: desktop) == (try ScreenRect([4000, 100, 600, 450])))
  }

  @Test("leaves no earlier frame, as off screen is no place to go back to")
  func leavesNothingToRestore() async throws {
    let desktop = try makeDesktop([[4000, 100, 600, 450]])
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)
    _ = await arranger.perform(.gatherStrays)

    #expect(await arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("asks only for the apps with a window to bring back")
  func asksForDeniedApps() async throws {
    let desktop = try makeDesktop(
      [[4000, 100, 600, 450], [100, 100, 600, 450]], access: .apps([]))

    #expect(await gather(desktop) == .needsAccess([editor]))
  }

  @Test("brings back a window of an app without a bundle identifier")
  func bringsBackAnUnbundledAppsWindow() async throws {
    let desktop = try makeDesktop([])
    desktop.open([
      SimulatedWindow(id: first, app: nil, frame: try ScreenRect([4000, 100, 600, 450]))
    ])

    #expect(await gather(desktop) == .done)
    #expect(await frame(of: first, on: desktop) == (try ScreenRect([2400, 100, 600, 450])))
  }

  @Test("needs access")
  func needsAccess() async throws {
    let desktop = try makeDesktop([[4000, 100, 600, 450]], access: .none)

    #expect(await gather(desktop) == .needsAccess([]))
  }
}
