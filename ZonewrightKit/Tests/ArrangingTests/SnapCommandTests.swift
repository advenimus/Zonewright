import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Snap a window")
@MainActor
struct SnapCommandTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)
  private let other = WindowID(rawValue: 2)
  private let startFrame: ScreenRect
  private let main: Display
  private let left: Display
  private let zones = Layout.threeColumns.zones.map(\.id)
  private let desktop: SimulatedDesktop
  private let arranger: Arranger

  init() throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    main = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 930),
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
    left = Display(
      id: DisplayID(rawValue: "left"),
      bounds: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800), currentSpace: nil)
    desktop = SimulatedDesktop(
      displays: [main, left],
      windows: [
        SimulatedWindow(id: other, app: editor, frame: startFrame),
        SimulatedWindow(id: window, app: editor, frame: startFrame),
      ],
      focusedWindow: other)
    arranger = Arranger(desktop: desktop, layout: .threeColumns)
  }

  @Test("the named window goes to the zone on the named display, focused or not")
  func placesTheNamedWindow() async throws {
    let outcome = await arranger.perform(.snap(window, [zones[1]], left.id))

    #expect(outcome == .done)
    let expected = try ScreenRect(x: -800, y: 0, width: 400, height: 800)
    #expect(await frame(of: window) == expected)
    #expect(await frame(of: other) == startFrame)
  }

  @Test("a window given several zones covers all of them")
  func coversSeveralZones() async throws {
    let outcome = await arranger.perform(.snap(window, [zones[2], zones[1]], main.id))

    #expect(outcome == .done)
    let expected = try ScreenRect(x: 500, y: 30, width: 1000, height: 900)
    #expect(await frame(of: window) == expected)
  }

  @Test("a snapped window can be restored")
  func remembersTheFreeFrame() async {
    _ = await arranger.perform(.snap(other, [zones[1]], main.id))

    #expect(await arranger.perform(.position(.restoreLast)) == .done)
    #expect(await frame(of: other) == startFrame)
  }

  @Test("a window, display or zone that is not there moves nothing")
  func reportsWhatIsMissing() async {
    #expect(
      await arranger.perform(.snap(WindowID(rawValue: 9), [zones[0]], main.id))
        == .nothingToDo(.windowGone))
    #expect(
      await arranger.perform(.snap(window, [zones[0]], DisplayID(rawValue: "unplugged")))
        == .nothingToDo(.noSuchDisplay))
    #expect(
      await arranger.perform(.snap(window, [zones[0], ZoneID()], main.id))
        == .nothingToDo(.noSuchZone))
    #expect(await arranger.perform(.snap(window, [], main.id)) == .nothingToDo(.noSuchZone))
    #expect(await frame(of: window) == startFrame)
  }

  @Test("with no access it reports that access is needed")
  func reportsMissingAccess() async {
    desktop.setAccess(.none)

    #expect(await arranger.perform(.snap(window, [zones[0]], main.id)) == .needsAccess([]))
  }

  @Test("without access to the window's app it asks for that app")
  func asksForTheApp() async {
    desktop.setAccess(.apps([]))

    #expect(await arranger.perform(.snap(window, [zones[0]], main.id)) == .needsAccess([editor]))
    #expect(arranger.accessRequest == .app(editor))
  }

  private func frame(of window: WindowID) async -> ScreenRect? {
    await desktop.snapshot().windows.first { $0.id == window }?.frame
  }
}
