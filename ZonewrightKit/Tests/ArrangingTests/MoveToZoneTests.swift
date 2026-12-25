import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Move to zone")
@MainActor
struct MoveToZoneTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)
  private let startFrame: ScreenRect
  private let wideDisplay: Display
  private let leftDisplay: Display

  init() throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    wideDisplay = Display(
      id: DisplayID(rawValue: "wide"),
      bounds: try ScreenRect(x: 0, y: 0, width: 3840, height: 1080),
      usableArea: try ScreenRect(x: 0, y: 30, width: 3840, height: 1050), currentSpace: nil)
    leftDisplay = Display(
      id: DisplayID(rawValue: "left"),
      bounds: try ScreenRect(x: -1500, y: 0, width: 1500, height: 900),
      usableArea: try ScreenRect(x: -1500, y: 0, width: 1500, height: 900), currentSpace: nil)
  }

  private func desktop(
    access: SimulatedAccess = .allApps, displays: [Display]? = nil, frame: ScreenRect? = nil,
    sizing: SimulatedWindow.Sizing = .any, quirk: SimulatedWindow.Quirk? = nil,
    focused: Bool = true, snapshotDelay: Duration = .zero
  ) -> SimulatedDesktop {
    SimulatedDesktop(
      access: access, displays: displays ?? [wideDisplay],
      windows: [
        SimulatedWindow(
          id: window, app: editor, frame: frame ?? startFrame, sizing: sizing, quirk: quirk)
      ],
      focusedWindow: focused ? window : nil, snapshotDelay: snapshotDelay)
  }

  @Test("zone 2 of three columns places the focused window in the middle third")
  func placesFocusedWindowInZone() async throws {
    let desktop = desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(2, nil))

    #expect(outcome == .done)
    let expected = try ScreenRect(x: 1280, y: 30, width: 1280, height: 1050)
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }

  @Test("with no access it reports that access is needed and moves nothing")
  func reportsMissingAccess() async {
    let desktop = desktop(access: .none)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(2, nil))

    #expect(outcome == .needsAccess([]))
    #expect(await desktop.snapshot().windows.map(\.frame) == [startFrame])
  }

  @Test("with no focused window there is nothing to do")
  func reportsNoFocusedWindow() async {
    let desktop = desktop(focused: false)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(2, nil))

    #expect(outcome == .nothingToDo(.noFocusedWindow))
    #expect(await desktop.snapshot().windows.map(\.frame) == [startFrame])
  }

  @Test("a zone number the layout does not have moves nothing", arguments: [0, 4, -1, Int.min])
  func reportsMissingZone(number: Int) async {
    let desktop = desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(number, nil))

    #expect(outcome == .nothingToDo(.noSuchZone))
    #expect(await desktop.snapshot().windows.map(\.frame) == [startFrame])
  }

  @Test("a window mostly on the second display moves to a zone of that display")
  func usesTheDisplayHoldingTheWindow() async throws {
    let frame = try ScreenRect(x: -500, y: 100, width: 800, height: 600)
    let desktop = desktop(displays: [wideDisplay, leftDisplay], frame: frame)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(3, nil))

    #expect(outcome == .done)
    let expected = try ScreenRect(x: -500, y: 0, width: 500, height: 900)
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }

  @Test("a named display is used instead of the one holding the window")
  func usesTheNamedDisplay() async throws {
    let desktop = desktop(displays: [wideDisplay, leftDisplay])
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(1, leftDisplay.id))

    #expect(outcome == .done)
    let expected = try ScreenRect(x: -1500, y: 0, width: 500, height: 900)
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }

  @Test("a display that is not connected moves nothing")
  func reportsMissingDisplay() async {
    let desktop = desktop()
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(1, DisplayID(rawValue: "unplugged")))

    #expect(outcome == .nothingToDo(.noSuchDisplay))
    #expect(await desktop.snapshot().windows.map(\.frame) == [startFrame])
  }

  @Test("a window with a minimum size stays on screen, and its real frame is reported")
  func reportsAdjustedFrame() async throws {
    let desktop = desktop(sizing: .atLeast(width: 1500, height: 400))
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let outcome = await arranger.perform(.moveToZone(3, nil))

    let expected = try ScreenRect(x: 2340, y: 30, width: 1500, height: 1050)
    #expect(outcome == .adjusted([Placement(window: window, frame: expected)]))
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }

  @Test("a window that will not move is reported as refused")
  func reportsRefusal() async {
    let desktop = desktop(quirk: .refuses)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    #expect(await arranger.perform(.moveToZone(2, nil)) == .refused(.windowRefused))
  }

  @Test("a window that closes while it is being placed leaves nothing to do")
  func reportsVanishedWindow() async {
    let desktop = desktop(quirk: .closesWhenPlaced)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    #expect(await arranger.perform(.moveToZone(2, nil)) == .nothingToDo(.windowGone))
  }

  @Test("a command given while another is running starts from where that one left the window")
  func runsCommandsOneAtATime() async throws {
    let desktop = desktop(
      displays: [wideDisplay, leftDisplay], snapshotDelay: .milliseconds(30))
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    let first = Task { await arranger.perform(.moveToZone(1, leftDisplay.id)) }
    let second = Task { await arranger.perform(.moveToZone(2, nil)) }

    #expect(await first.value == .done)
    #expect(await second.value == .done)
    let expected = try ScreenRect(x: -1000, y: 0, width: 500, height: 900)
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }

  @Test(
    "a window goes to the display showing most of it, or to the first one when none shows it",
    arguments: [-300.0, 10_000.0])
  func choosesTheDisplay(x: Double) async throws {
    let frame = try ScreenRect(x: x, y: 100, width: 800, height: 600)
    let desktop = desktop(displays: [wideDisplay, leftDisplay], frame: frame)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    #expect(await arranger.perform(.moveToZone(1, nil)) == .done)
    let expected = try ScreenRect(x: 0, y: 30, width: 1280, height: 1050)
    #expect(await desktop.snapshot().windows.map(\.frame) == [expected])
  }
}
