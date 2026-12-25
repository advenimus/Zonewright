import Arranging
import DesktopKit
import DesktopSimulation
import Foundation
import Library
import Testing
import ZoneModel

@Suite("The layout of each display")
@MainActor
struct LayoutChoiceTests {
  private let window = WindowID(rawValue: 1)
  private let main: Display
  private let left: Display
  private let library = makeLibrary(Layout.starting)

  init() throws {
    main = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: 0, y: 0, width: 1200, height: 800), currentSpace: nil)
    left = Display(
      id: DisplayID(rawValue: "left"),
      bounds: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: -1200, y: 0, width: 1200, height: 800), currentSpace: nil)
  }

  /// The window starts on the main display, or wholly on the left one with a negative `x`.
  private func desktop(
    access: SimulatedAccess = .allApps, focused: Bool = true, x: Double = 100
  ) throws -> SimulatedDesktop {
    SimulatedDesktop(
      access: access, displays: [main, left],
      windows: [
        SimulatedWindow(
          id: window, app: AppID(rawValue: "com.example.editor"),
          frame: try ScreenRect(x: x, y: 100, width: 600, height: 500))
      ],
      focusedWindow: focused ? window : nil)
  }

  private func frame(_ desktop: SimulatedDesktop) async -> ScreenRect? {
    await desktop.frame(of: window)
  }

  @Test("a display uses the layout assigned to it, and one with none assigned the first")
  func usesTheAssignedLayout() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, library: library)
    try library.assign(Layout.halves.id, to: main.id)

    #expect(await arranger.perform(.moveToZone(2, nil)) == .done)
    #expect(await frame(desktop) == (try ScreenRect(x: 600, y: 0, width: 600, height: 800)))
    #expect(await arranger.perform(.moveToZone(2, left.id)) == .done)
    #expect(await frame(desktop) == (try ScreenRect(x: -800, y: 0, width: 400, height: 800)))
  }

  @Test("switching gives the named display a layout, without moving anything")
  func switchesTheNamedDisplay() async throws {
    let desktop = try desktop()
    let arranger = Arranger(desktop: desktop, library: library)
    let before = await frame(desktop)

    let outcome = await arranger.perform(.switchLayout(Layout.mainAndSidebar.id, left.id))

    #expect(outcome == .done)
    #expect(library.layout(for: left.id) == Layout.mainAndSidebar)
    #expect(library.layout(for: main.id) == Layout.threeColumns)
    #expect(await frame(desktop) == before)
  }

  @Test("switching with no display named means the one holding the focused window")
  func switchesTheFocusedDisplay() async throws {
    let arranger = Arranger(desktop: try desktop(), library: library)

    #expect(await arranger.perform(.switchLayout(Layout.halves.id, nil)) == .done)

    #expect(library.layout(for: main.id) == Layout.halves)
    #expect(library.layout(for: left.id) == Layout.threeColumns)
  }

  @Test("cycling gives the display of the focused window the next layout, and then the first again")
  func cycles() async throws {
    let arranger = Arranger(desktop: try desktop(), library: library)

    var seen: [String] = []
    for _ in 1...3 {
      #expect(await arranger.perform(.cycleLayout) == .done)
      seen.append(library.layout(for: main.id).name)
    }

    #expect(seen == ["Halves", "Main and sidebar", "Three columns"])
    #expect(library.layout(for: left.id) == Layout.threeColumns)
  }

  @Test("cycling and switching follow the focused window to a display that is not the first")
  func actsOnTheDisplayOfTheFocusedWindow() async throws {
    let arranger = Arranger(desktop: try desktop(x: -1100), library: library)

    #expect(await arranger.perform(.cycleLayout) == .done)

    #expect(library.layout(for: left.id) == Layout.halves)
    #expect(library.layout(for: main.id) == Layout.threeColumns)

    #expect(await arranger.perform(.switchLayout(Layout.mainAndSidebar.id, nil)) == .done)

    #expect(library.layout(for: left.id) == Layout.mainAndSidebar)
    #expect(library.layout(for: main.id) == Layout.threeColumns)
  }

  @Test("cycling needs a focused window, to know which display is meant")
  func cyclingNeedsAWindow() async throws {
    let arranger = Arranger(desktop: try desktop(focused: false), library: library)

    #expect(await arranger.perform(.cycleLayout) == .nothingToDo(.noFocusedWindow))

    #expect(library.layout(for: main.id) == Layout.threeColumns)
  }

  @Test("without access, a named display can still be switched, but none can be found")
  func switchesWithoutAccess() async throws {
    let arranger = Arranger(desktop: try desktop(access: .none), library: library)

    #expect(await arranger.perform(.cycleLayout) == .needsAccess([]))
    #expect(await arranger.perform(.switchLayout(Layout.halves.id, main.id)) == .done)

    #expect(library.layout(for: main.id) == Layout.halves)
  }

  @Test("a choice that cannot be written is reported, not taken on")
  func reportsAChoiceNotSaved() async throws {
    let folder = newLibraryFolder()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data(#"{"schema":2,"records":[]}"#.utf8).write(
      to: folder.appending(path: "machine.json"))
    let library = makeLibrary(Layout.starting, in: folder)
    let arranger = Arranger(desktop: try desktop(), library: library)

    #expect(
      await arranger.perform(.switchLayout(Layout.halves.id, main.id)) == .refused(.notSaved))

    #expect(library.layout(for: main.id) == Layout.threeColumns)
  }

  @Test("a switch that nobody waits for any more changes nothing")
  func leavesTheChoiceWhenCancelled() async throws {
    let arranger = Arranger(desktop: try desktop(), library: library)

    // Cancelled before it can start, as both run on the main actor.
    let cycling = Task { await arranger.perform(.cycleLayout) }
    cycling.cancel()

    #expect(await cycling.value == .nothingToDo(.cancelled))
    #expect(library.layout(for: main.id) == Layout.threeColumns)
  }

  @Test("a layout or a display that is not there changes nothing")
  func reportsWhatIsMissing() async throws {
    let arranger = Arranger(desktop: try desktop(), library: library)
    let unplugged = DisplayID(rawValue: "unplugged")

    #expect(
      await arranger.perform(.switchLayout(LayoutID(), main.id))
        == .nothingToDo(.noSuchLayout))
    #expect(
      await arranger.perform(.switchLayout(Layout.halves.id, unplugged))
        == .nothingToDo(.noSuchDisplay))

    #expect(library.layout(for: main.id) == Layout.threeColumns)
    #expect(library.layout(for: unplugged) == Layout.threeColumns)
  }
}
