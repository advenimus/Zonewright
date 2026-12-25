import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// One display with a usable area of 1500 by 900 points at (0, 30), in three columns of 500.
@Suite("Filling the layout")
@MainActor
struct FillLayoutTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let mail = AppID(rawValue: "com.example.mail")

  /// A window of 200 by 200 points whose centre is this far from the left.
  private func window(
    _ number: UInt32, centre: Double, app: AppID? = nil, quirk: SimulatedWindow.Quirk? = nil
  ) throws -> SimulatedWindow {
    SimulatedWindow(
      id: id(number), app: app ?? editor, frame: try ScreenRect([centre - 100, 400, 200, 200]),
      quirk: quirk)
  }

  private func id(_ number: UInt32) -> WindowID { WindowID(rawValue: number) }

  private func zone(_ number: Int) throws -> ScreenRect {
    try ScreenRect([Double(number - 1) * 500, 30, 500, 900])
  }

  private func makeDesktop(
    _ windows: [SimulatedWindow], focused: UInt32? = 1, access: SimulatedAccess = .allApps,
    currentSpace: SpaceID? = nil, spaces: [Space] = []
  ) throws -> SimulatedDesktop {
    SimulatedDesktop(
      access: access,
      displays: [
        Display(
          id: DisplayID(rawValue: "main"), bounds: try ScreenRect([0, 0, 1500, 930]),
          usableArea: try ScreenRect([0, 30, 1500, 900]), currentSpace: currentSpace,
          spaces: spaces),
        Display(
          id: DisplayID(rawValue: "right"), bounds: try ScreenRect([1500, 0, 1500, 900]),
          usableArea: try ScreenRect([1500, 0, 1500, 900]), currentSpace: nil),
      ],
      windows: windows, focusedWindow: focused.map(id))
  }

  private func arranger(_ desktop: SimulatedDesktop) -> Arranger {
    Arranger(desktop: desktop, layout: .threeColumns)
  }

  private func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<2000 where !condition() { try await Task.sleep(for: .milliseconds(1)) }
    try #require(condition())
  }

  private func frames(_ numbers: [UInt32], on desktop: SimulatedDesktop) async -> [ScreenRect?] {
    var frames: [ScreenRect?] = []
    for number in numbers { frames.append(await desktop.frame(of: id(number))) }
    return frames
  }

  @Test("zones keep the gap and margin, and Restore Last still takes it all back")
  func keepsTheSpacing() async throws {
    let windows = [try window(1, centre: 250), try window(2, centre: 1250)]
    let desktop = try makeDesktop(windows)
    let arranger = arranger(desktop)
    arranger.snapSettings.spacing = Spacing(gap: 10, margin: 20)

    #expect(await arranger.perform(.fillLayout) == .done)

    #expect(
      await frames([1, 2], on: desktop) == [
        try ScreenRect([20, 50, 480, 860]), try ScreenRect([1000, 50, 480, 860]),
      ])
    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1, 2], on: desktop) == windows.map(\.frame))
  }

  @Test("gives the focused window the nearest zone first, then the others front to back")
  func fillsFocusedThenFrontToBack() async throws {
    let desktop = try makeDesktop(
      [window(1, centre: 1100), window(2, centre: 1150), window(3, centre: 1200)], focused: 3)

    #expect(await arranger(desktop).perform(.fillLayout) == .done)
    #expect(await frames([1, 2, 3], on: desktop) == [try zone(2), try zone(1), try zone(3)])
  }

  @Test("shares the last zones evenly among windows that are left over")
  func sharesTheLastZones() async throws {
    let desktop = try makeDesktop([
      window(1, centre: 200), window(2, centre: 700), window(3, centre: 1200),
      window(4, centre: 200), window(5, centre: 200),
    ])

    #expect(await arranger(desktop).perform(.fillLayout) == .done)
    #expect(
      await frames([1, 2, 3, 4, 5], on: desktop)
        == [try zone(1), try zone(2), try zone(3), try zone(3), try zone(2)])
  }

  @Test("leaves other displays, hidden windows and windows their apps do not count")
  func leavesOtherWindows() async throws {
    let desktop = try makeDesktop([
      window(1, centre: 200), window(2, centre: 2000), window(3, centre: 700),
      window(4, centre: 700, app: mail, quirk: .unlisted),
    ])
    desktop.hide(id(3))
    let before = await frames([2, 3, 4], on: desktop)

    #expect(await arranger(desktop).perform(.fillLayout) == .done)
    #expect(await frames([1], on: desktop) == [try zone(1)])
    #expect(await frames([2, 3, 4], on: desktop) == before)
  }

  @Test("fills with the windows it may move, and names the other apps in one notice")
  func namesDeniedApps() async throws {
    let desktop = try makeDesktop(
      [window(1, centre: 200), window(2, centre: 200, app: mail), window(3, centre: 200)],
      access: .apps([editor]))
    let filling = arranger(desktop)

    #expect(await filling.perform(.fillLayout) == .needsAccess([mail]))
    #expect(filling.accessRequest == .app(mail))
    #expect(await frames([1, 3], on: desktop) == [try zone(1), try zone(2)])
  }

  @Test("does nothing in a full-screen Space, without windows or without access")
  func refuses() async throws {
    let space = SpaceID(rawValue: "full")
    let fullScreen = try makeDesktop(
      [window(1, centre: 200)], currentSpace: space,
      spaces: [Space(id: space, isFullScreen: true)])
    let empty = try makeDesktop([])
    let denied = try makeDesktop([window(1, centre: 200)], access: .none)

    #expect(await arranger(fullScreen).perform(.fillLayout) == .nothingToDo(.fullScreenSpace))
    #expect(await arranger(empty).perform(.fillLayout) == .nothingToDo(.noWindows))
    #expect(await arranger(denied).perform(.fillLayout) == .needsAccess([]))
  }

  @Test("is taken back for every window by one Restore Last")
  func restoresTheWholeRun() async throws {
    let desktop = try makeDesktop([window(1, centre: 700), window(2, centre: 300)])
    let before = await frames([1, 2], on: desktop)
    let filling = arranger(desktop)
    _ = await filling.perform(.fillLayout)

    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1, 2], on: desktop) == before)
    #expect(await filling.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("goes back to the zone a window was in before, which keeps its earlier frame")
  func restoresAZonedWindowToItsZone() async throws {
    let desktop = try makeDesktop([window(1, centre: 200), window(2, centre: 300)])
    let start = await frames([1], on: desktop)
    let filling = arranger(desktop)
    _ = await filling.perform(.moveToZone(3, nil))
    _ = await filling.perform(.fillLayout)

    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1], on: desktop) == [try zone(3)])
    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1], on: desktop) == start)
  }

  @Test("leaves a window that has been moved since, which Restore Last then treats by itself")
  func leavesMovedWindows() async throws {
    let desktop = try makeDesktop([window(1, centre: 200), window(2, centre: 700)])
    let before = await frames([1, 2], on: desktop)
    let filling = arranger(desktop)
    _ = await filling.perform(.fillLayout)
    _ = await filling.perform(.moveToZone(3, nil))

    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1, 2], on: desktop) == [before[0], try zone(2)])

    desktop.click(id(2))
    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([2], on: desktop) == [before[1]])
  }

  @Test("is taken back by one Restore Last when the layout was filled twice")
  func restoresAfterFillingTwice() async throws {
    let desktop = try makeDesktop([window(1, centre: 700), window(2, centre: 300)])
    let before = await frames([1, 2], on: desktop)
    let filling = arranger(desktop)
    _ = await filling.perform(.fillLayout)
    _ = await filling.perform(.fillLayout)

    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1, 2], on: desktop) == before)
    #expect(await filling.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("is taken back from a focused window that would not move")
  func restoresFromARefusingFocusedWindow() async throws {
    let desktop = try makeDesktop([
      window(1, centre: 200, quirk: .refuses), window(2, centre: 300),
    ])
    let before = await frames([1, 2], on: desktop)
    let filling = arranger(desktop)

    #expect(await filling.perform(.fillLayout) == .refused(.windowRefused))
    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1, 2], on: desktop) == before)
    #expect(await filling.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("is taken back from a focused window that may not be moved")
  func restoresFromADeniedFocusedWindow() async throws {
    let desktop = try makeDesktop(
      [window(1, centre: 200, app: mail), window(2, centre: 300)], access: .apps([editor]))
    let before = await frames([1, 2], on: desktop)
    let filling = arranger(desktop)

    #expect(await filling.perform(.fillLayout) == .needsAccess([mail]))
    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1, 2], on: desktop) == before)
  }

  @Test("is not taken back from a focused window that was dragged away since")
  func keepsTheRunForADraggedWindow() async throws {
    let desktop = try makeDesktop([window(1, centre: 200), window(2, centre: 700)])
    let filling = arranger(desktop)
    _ = await filling.perform(.fillLayout)
    desktop.move(id(1), to: try ScreenRect([50, 50, 300, 300]))

    #expect(await filling.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
    #expect(await frames([2], on: desktop) == [try zone(2)])
  }

  @Test("leaves a focused window that was put back where the fill found it to be restored alone")
  func restoresAPutBackWindowByItself() async throws {
    let desktop = try makeDesktop([window(1, centre: 200), window(2, centre: 700)])
    let start = await frames([1], on: desktop)
    let filling = arranger(desktop)
    _ = await filling.perform(.position(.leftHalf))
    _ = await filling.perform(.fillLayout)
    _ = await filling.perform(.position(.leftHalf))

    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([1], on: desktop) == start)
    #expect(await frames([2], on: desktop) == [try zone(2)])
  }

  @Test("has nothing to take back when no window moved")
  func restoresNothingWhenNoWindowMoved() async throws {
    let desktop = try makeDesktop([window(1, centre: 200, quirk: .refuses)])
    let filling = arranger(desktop)
    _ = await filling.perform(.fillLayout)

    #expect(await filling.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("without a focused window fills the display of the front one")
  func fillsTheFrontWindowsDisplay() async throws {
    let desktop = try makeDesktop(
      [window(1, centre: 2200), window(2, centre: 200)], focused: nil)

    #expect(await arranger(desktop).perform(.fillLayout) == .done)
    #expect(
      await frames([1, 2], on: desktop)
        == [try ScreenRect([2000, 0, 500, 900]), try ScreenRect([100, 400, 200, 200])])
  }

  @Test("is taken back for every window by a Restore Last given before they have settled")
  func restoresARunStillUnderWay() async throws {
    let desktop = try makeDesktop([
      window(1, centre: 700), window(2, centre: 300, quirk: .movesLate),
    ])
    let before = await frames([1, 2], on: desktop)
    let filling = arranger(desktop)
    desktop.holdSettling()
    let fill = Task { await filling.perform(.fillLayout) }
    try await waitUntil { desktop.placementsAsked.count == 2 }
    let restore = Task { await filling.perform(.position(.restoreLast)) }
    // Without the second move the check below fails, rather than the wait never ending.
    try? await waitUntil { desktop.placementsAsked.count == 4 }
    desktop.letSettle()

    #expect(await fill.value == .nothingToDo(.superseded))
    #expect(await restore.value == .done)
    #expect(await frames([1, 2], on: desktop) == before)
  }

  @Test("takes a window that was off every display back onto one")
  func restoresAnOffScreenWindowInReach() async throws {
    let desktop = try makeDesktop([window(1, centre: 200), window(2, centre: 4100)])
    let filling = arranger(desktop)
    _ = await filling.perform(.fillLayout)

    #expect(await filling.perform(.position(.restoreLast)) == .done)
    #expect(await frames([2], on: desktop) == [try ScreenRect([1300, 400, 200, 200])])
  }
}
