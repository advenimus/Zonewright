import Arranging
import DesktopKit
import DesktopSimulation
import Foundation
import Library
import Testing
import ZoneModel

/// The window is on the main display. Every display uses three columns at first.
@Suite("The menu bar panel")
@MainActor
struct PanelTests {
  private let bench: SpaceBench
  private var arranger: Arranger { bench.arranger }
  private var desktop: SimulatedDesktop { bench.desktop }
  private var zones: [Zone] { Layout.threeColumns.zones }

  init() async throws {
    bench = try SpaceBench()
    try await bench.start()
  }

  private func open(at point: ScreenPoint? = nil) async {
    arranger.openPanel(at: point)
    await arranger.readPanelWindow()
  }

  private func take(_ spot: PanelSpot) -> PanelChoice? {
    arranger.takeFromPanel(spot, under: nil)
  }

  private func run(_ choice: PanelChoice?) async throws -> Outcome {
    guard case .run(let command, let window) = try #require(choice) else {
      Issue.record("Not a command: \(String(describing: choice))")
      return .nothingToDo(.cancelled)
    }
    return await arranger.perform(command, on: window)
  }

  // MARK: The window it is for

  @Test("a zone closes it and takes the window that was in front, even once another has focus")
  func movesTheWindowThatWasInFront() async throws {
    await open()
    let other = WindowID(rawValue: 2)
    let start = try ScreenRect(x: 50, y: 50, width: 300, height: 300)
    desktop.open([SimulatedWindow(id: other, app: nil, frame: start)])
    _ = await desktop.focus(other)

    let choice = take(.zone(zones[1].id))

    #expect(arranger.panel == nil)
    #expect(try await run(choice) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 400, y: 0, width: 400, height: 800))
    #expect(await desktop.frame(of: other) == start)
  }

  @Test("a number places the window as its zone does, and one without a zone does nothing")
  func takesNumbers() async throws {
    await open()
    #expect(arranger.pressInPanel(.number(4), under: nil) == nil)
    #expect(arranger.pressInPanel(.number(Int.min), under: nil) == nil)
    #expect(arranger.panel != nil)

    let choice = arranger.pressInPanel(.number(3), under: nil)

    #expect(choice == .run(.snap(bench.window, [zones[2].id], bench.main.id), on: bench.window))
    #expect(arranger.panel == nil)
  }

  @Test("a command from it, or a shortcut meanwhile, acts on that window while none has focus")
  func actsWithoutFocus() async throws {
    await open()
    // The panel has the keys, so the app in front may say that no window has focus.
    desktop.focusNothing()

    #expect(await arranger.perform(.moveToZone(2, nil)) == .done)
    #expect(arranger.zonesOfPanelWindow == [zones[1].id])

    let choice = arranger.runFromPanel(.step(.right))
    #expect(arranger.panel == nil)
    #expect(try await run(choice) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 800, y: 0, width: 400, height: 800))
    #expect(await arranger.perform(.step(.left)) == .nothingToDo(.noFocusedWindow))
  }

  @Test("a zone chosen before the window was found goes to the focused window")
  func worksBeforeTheWindowIsKnown() async throws {
    arranger.openPanel(at: nil)
    let choice = take(.zone(zones[0].id))
    #expect(choice == .run(.moveToZone(1, arranger.displays[0].id), on: nil))
    #expect(arranger.panel == nil)
    #expect(try await run(choice) == .done)
  }

  @Test("an answer about the window of an earlier opening is dropped")
  func dropsALateAnswer() async throws {
    arranger.openPanel(at: nil)
    desktop.afterNextSnapshot { [arranger] in
      await MainActor.run {
        arranger.closePanel()
        arranger.openPanel(at: nil)
      }
    }
    await arranger.readPanelWindow()
    #expect(arranger.panel?.hasReadWindow == false)
  }

  // MARK: Displays

  @Test("it starts at the display with the window in front, and without one at the one clicked")
  func startsAtTheRightDisplay() async throws {
    let onTheLeft = ScreenPoint(x: -100, y: 5)
    await open(at: onTheLeft)
    #expect(arranger.panelDisplay == bench.main)

    desktop.close(bench.window)
    await open(at: onTheLeft)
    #expect(arranger.panelDisplay?.id == bench.left.id)
    #expect(arranger.obstacle(to: .zone(zones[0].id)) == .noWindow)
  }

  @Test("picking a display keeps it open, and its zones then take the window there")
  func picksADisplay() async throws {
    await open()
    #expect(take(.display(bench.left.id)) == nil)
    #expect(arranger.panelDisplay?.id == bench.left.id)
    #expect(arranger.zonesOfPanelWindow == [])

    #expect(try await run(take(.zone(zones[0].id))) == .done)
    #expect(try await bench.frame() == ScreenRect(x: -1200, y: 0, width: 400, height: 800))
  }

  @Test("Fill fills the display it shows")
  func fillsItsDisplay() async throws {
    let other = WindowID(rawValue: 2)
    let start = try ScreenRect(x: -1100, y: 100, width: 300, height: 300)
    desktop.open([
      SimulatedWindow(id: other, app: AppID(rawValue: "com.example.mail"), frame: start)
    ])
    _ = await desktop.focus(bench.window)
    let before = await bench.frame()
    await open()
    _ = take(.display(bench.left.id))

    #expect(try await run(take(.action(.fillLayout))) == .done)

    #expect(arranger.panel == nil)
    #expect(await bench.frame() == before)
    #expect(
      try await desktop.frame(of: other) == ScreenRect(x: -1200, y: 0, width: 400, height: 800))
  }

  @Test("filling a display that is empty or gone does nothing")
  func fillsNothing() async {
    #expect(await arranger.perform(.fillDisplay(bench.left.id)) == .nothingToDo(.noWindows))
    let gone = DisplayID(rawValue: "gone")
    #expect(await arranger.perform(.fillDisplay(gone)) == .nothingToDo(.noSuchDisplay))
  }

  // MARK: Layouts

  @Test("a layout is tried while it is pointed at, and used on a click, with the panel left open")
  func triesAndUsesALayout() async throws {
    await open()
    arranger.pointInPanel(at: .layout(Layout.threeColumns.id))
    #expect(arranger.layoutTriedInPanel == nil)
    arranger.pointInPanel(at: .layout(Layout.halves.id))
    #expect(arranger.layoutTriedInPanel == .halves)
    #expect(arranger.layout(for: bench.main) == .threeColumns)

    #expect(try await run(take(.layout(Layout.halves.id))) == .done)

    #expect(arranger.panel != nil)
    #expect(arranger.layoutTriedInPanel == nil)
    #expect(arranger.layout(for: bench.main) == .halves)
    #expect(arranger.layout(for: bench.left) == .threeColumns)
  }

  @Test("a layout chosen in the panel is not named, but one switched on another display is")
  func namesOnlyWhatThePanelDoesNotShow() async throws {
    await open()

    #expect(try await run(take(.layout(Layout.halves.id))) == .done)
    #expect(bench.announced.isEmpty)
    #expect(await arranger.perform(.showLayout(Layout.halves.id, bench.left.id)) == .done)

    #expect(bench.announced == ["left: Halves"])
  }

  @Test("where the Space has a layout of its own, a click changes that one")
  func usesALayoutInASpace() async throws {
    _ = await arranger.perform(
      .switchSpaceLayout(Layout.halves.id, bench.mail, bench.main.id))
    await open()

    #expect(try await run(take(.layout(Layout.mainAndSidebar.id))) == .done)

    #expect(arranger.layout(for: bench.main) == .mainAndSidebar)
    #expect(bench.library.layout(for: bench.main.id) == .threeColumns)
  }

  @Test("the next layout is that of the display it shows, and the last is followed by the first")
  func goesToTheNextLayout() async throws {
    let layouts = bench.library.layouts
    await open()
    for next in layouts.dropFirst() + layouts.prefix(1) {
      let command = try #require(arranger.nextLayoutInPanel)
      #expect(try await run(arranger.runFromPanel(command)) == .done)
      #expect(arranger.layout(for: bench.main) == next)
    }
    #expect(arranger.panel != nil)
  }

  // MARK: What closes it

  @Test("Focus Mode keeps it open, and the other actions and a scene close it")
  func closesAfterActions() async throws {
    _ = await arranger.perform(.saveScene("Desk"))
    let scene = try #require(bench.library.scenes.first).id
    await open()
    #expect(take(.action(.focusMode)) == .run(.toggleFocusMode, on: bench.window))
    #expect(arranger.panel != nil)

    let closing: [(PanelSpot, Command)] = [
      (.action(.gatherWindows), .gatherStrays), (.action(.resetZoneSizes), .resetZoneSizes),
      (.scene(scene), .restoreScene(scene)),
    ]
    for (spot, command) in closing {
      await open()
      #expect(take(spot) == .run(command, on: bench.window))
      #expect(arranger.panel == nil)
    }
  }

  @Test("Escape, Command E, comma and Q close it, and the menu does not")
  func closesOnKeys() async {
    let closing: [(PanelKey, PanelChoice?)] = [
      (.cancel, nil), (.editLayouts, .editLayouts), (.settings, .settings), (.quit, .quit),
    ]
    for (key, choice) in closing {
      await open()
      #expect(arranger.pressInPanel(key, under: nil) == choice)
      #expect(arranger.panel == nil)
    }
    await open()
    #expect(take(.more) == .more)
    #expect(arranger.panel != nil)
    #expect(take(.newLayout) == .newLayout)
    #expect(arranger.panel == nil)
    #expect(take(.more) == nil)
  }

  @Test("another Space, or displays that change, close it")
  func closesOnDesktopChanges() async throws {
    await open()
    desktop.changeSpaces()
    try await bench.waitUntil { arranger.panel == nil }

    await open()
    desktop.connect([bench.main])
    try await bench.waitUntil { arranger.panel == nil }
  }

  @Test("it and the snap palette are not open together")
  func closesThePalette() async {
    _ = await arranger.perform(.showPalette)
    arranger.openPanel(at: nil)
    #expect(arranger.palette == nil)
  }

  // MARK: What cannot be done

  @Test("without access, a click on what moves windows says so and leaves it open")
  func explainsMissingAccess() async throws {
    desktop.setAccess(.none)
    try await bench.waitUntil { arranger.access == Access.none }
    await open()

    let needing: [PanelSpot] = [
      .zone(zones[0].id), .action(.fillLayout), .action(.gatherWindows), .action(.resetZoneSizes),
    ]
    for spot in needing { #expect(take(spot) == .explain(.noAccess)) }
    #expect(arranger.pressInPanel(.number(1), under: nil) == .explain(.noAccess))
    #expect(arranger.panel?.explained == .noAccess)

    arranger.pointInPanel(at: .settings)
    #expect(arranger.panel?.explained == nil)
    #expect(take(.action(.focusMode)) == .run(.toggleFocusMode, on: bench.window))
    #expect(take(.layout(Layout.halves.id)) != nil)
    #expect(arranger.panel != nil)
  }

  @Test("over a full-screen window it says that there are no zones")
  func explainsFullScreen() async throws {
    try await bench.show(bench.film)
    await open()
    #expect(take(.zone(zones[0].id)) == .explain(.fullScreen))
    #expect(take(.action(.fillLayout)) == .explain(.fullScreen))

    _ = take(.display(bench.left.id))
    #expect(arranger.obstacle(to: .zone(zones[0].id)) == nil)
  }

  @Test("the pointer leaving something does not undo where the arrows went")
  func keepsWhatTheArrowsChose() async {
    await open()
    arranger.pointInPanel(at: .settings)
    arranger.stopPointingInPanel(at: .more)
    #expect(arranger.panel?.spot == .settings)
    arranger.stopPointingInPanel(at: .settings)
    #expect(arranger.panel?.spot == nil)

    arranger.pointInPanel(at: .settings)
    _ = arranger.pressInPanel(.arrow(.right), under: nil)
    #expect(arranger.panel?.spot == .more)
    #expect(arranger.panel?.isSpotFromKeys == true)
    arranger.stopPointingInPanel(at: .more)
    #expect(arranger.panel?.spot == .more)
  }

  // MARK: An app that is slow to answer

  @Test("the window in front is known before its app answers, and a late answer still counts")
  func knowsTheWindowOfASlowApp() async throws {
    let other = WindowID(rawValue: 2)
    let frame = try ScreenRect(x: -900, y: 100, width: 300, height: 300)
    desktop.open([
      SimulatedWindow(id: other, app: AppID(rawValue: "com.example.editor"), frame: frame)
    ])
    let (answers, answer) = AsyncStream<Void>.makeStream()
    desktop.beforeNextFocusAnswer { for await _ in answers { break } }

    arranger.openPanel(at: nil)
    let reading = Task { await arranger.readPanelWindow() }
    try await bench.waitUntil { arranger.panel?.hasReadWindow == true }
    arranger.panelTakesKeys()
    #expect(arranger.panel?.window?.id == other)
    #expect(arranger.obstacle(to: .zone(zones[0].id)) == nil)

    answer.yield()
    await reading.value
    #expect(arranger.panel?.window?.id == bench.window)
    #expect(arranger.panelDisplay == bench.main)
  }

  @Test("an app that lost the keys to the panel and says it has no focused window is not believed")
  func keepsTheWindowWithoutFocus() async throws {
    let (answers, answer) = AsyncStream<Void>.makeStream()
    desktop.beforeNextFocusAnswer { for await _ in answers { break } }
    arranger.openPanel(at: nil)
    let reading = Task { await arranger.readPanelWindow() }
    try await bench.waitUntil { arranger.panel?.hasReadWindow == true }

    arranger.panelTakesKeys()
    desktop.focusNothing()
    answer.yield()
    await reading.value

    #expect(arranger.panel?.window?.id == bench.window)
    #expect(try await run(take(.zone(zones[1].id))) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 400, y: 0, width: 400, height: 800))
  }

  @Test("an app that has no focused window while it still has the keys is believed")
  func believesAnAppWithoutFocus() async {
    desktop.focusNothing()
    await open()
    #expect(arranger.panel?.window == nil)
    #expect(arranger.obstacle(to: .zone(zones[0].id)) == .noWindow)
  }

  // MARK: The whole display

  @Test("a layout can be given to the whole display from a Space that has its own")
  func usesALayoutForTheWholeDisplay() async throws {
    _ = await arranger.perform(.switchSpaceLayout(Layout.halves.id, bench.mail, bench.main.id))
    _ = await arranger.perform(.switchSpaceLayout(Layout.halves.id, bench.code, bench.main.id))
    await open()

    let choice = arranger.runFromPanel(
      .switchWholeDisplay(Layout.mainAndSidebar.id, bench.main.id))

    #expect(arranger.panel != nil)
    #expect(try await run(choice) == .done)
    #expect(bench.library.layout(for: bench.main.id) == .mainAndSidebar)
    #expect(arranger.layout(for: bench.main) == .mainAndSidebar)
    // Only the Space that shows gives up its own.
    #expect(arranger.spaceWithOwnLayout(on: bench.main) == nil)
    #expect(bench.library.ownLayout(of: bench.code, on: bench.main.id) == .halves)
    let gone = DisplayID(rawValue: "gone")
    #expect(
      await arranger.perform(.switchWholeDisplay(Layout.halves.id, gone))
        == .nothingToDo(.noSuchDisplay))
  }

  // MARK: Layouts that cannot be changed

  @Test("a new layout is not offered while the layouts cannot be changed")
  func explainsAReadOnlyLibrary() async throws {
    let folder = newLibraryFolder()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data(#"{"schema": 999, "records": []}"#.utf8)
      .write(to: folder.appending(path: "library.json"))
    let library = makeLibrary(Layout.starting, in: folder)
    try #require(library.isReadOnly)
    let arranger = Arranger(desktop: desktop, library: library)
    arranger.openPanel(at: nil)

    #expect(arranger.takeFromPanel(.newLayout, under: nil) == .explain(.readOnly))
    #expect(arranger.panel != nil)
  }
}
