import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Action links")
@MainActor
struct LinkTests {
  private let editor = AppID(rawValue: "com.example.editor")
  private let window = WindowID(rawValue: 1)
  private let space = SpaceID(rawValue: "work")
  private let startFrame: ScreenRect
  private let desktop: SimulatedDesktop
  private let arranger: Arranger

  /// Two displays of 3000 by 1000, the second to the right of the first.
  init() throws {
    startFrame = try ScreenRect(x: 100, y: 100, width: 800, height: 600)
    let displays = try [("right", 3000.0), ("left", 0.0)].map { name, x in
      let area = try ScreenRect(x: x, y: 0, width: 3000, height: 1000)
      return Display(
        id: DisplayID(rawValue: name), name: "Studio \(name)", bounds: area, usableArea: area,
        currentSpace: SpaceID(rawValue: "work"), spaces: [Space(id: SpaceID(rawValue: "work"))])
    }
    desktop = SimulatedDesktop(
      displays: displays,
      windows: [SimulatedWindow(id: WindowID(rawValue: 1), app: editor, frame: startFrame)],
      focusedWindow: window)
    arranger = Arranger(desktop: desktop, library: makeLibrary([.threeColumns, .halves]))
  }

  private func frame() async -> ScreenRect? {
    await desktop.frame(of: window)
  }

  @Test(
    "while link actions are off a link does nothing, and only the first says how to turn them on",
    arguments: ["zonewright://run/move-to-zone?zone=2", "zonewright://run/quit"])
  func ignoresLinksWhileOff(link: String) async {
    let first = await arranger.follow(link)
    let second = await arranger.follow("zonewright://run/move-to-zone?zone=1")

    #expect(first == .actionsOff)
    #expect(second == .ignored)
    #expect(await frame() == startFrame)
  }

  @Test(
    "a zone link moves the window in front, on the display named by number from the left or by name",
    arguments: [
      ("zone=2", 1000.0), ("zone=2&display=2", 4000), ("zone=2&display=studio%20RIGHT", 4000),
    ])
  func movesToZone(query: String, x: Double) async throws {
    arranger.runsLinkActions = true

    let result = await arranger.follow("zonewright://run/move-to-zone?\(query)")

    #expect(result == .ran(.done))
    #expect(try await frame() == ScreenRect(x: x, y: 0, width: 1000, height: 1000))
  }

  @Test(
    "a name or a display that is not there does nothing",
    arguments: [
      ("move-to-zone?zone=1&display=3", Reason.noSuchDisplay),
      ("move-to-zone?zone=1&display=0", .noSuchDisplay),
      ("move-to-zone?zone=1&display=-9223372036854775808", .noSuchDisplay),
      ("move-to-zone?zone=1&display=9223372036854775807", .noSuchDisplay),
      ("switch-layout?name=Halves&display=Other", .noSuchDisplay),
      ("switch-layout?name=Quarters", .noSuchLayout),
      ("run-scene?name=Morning", .noSuchScene),
    ])
  func reportsWhatIsNotThere(run: String, reason: Reason) async {
    arranger.runsLinkActions = true

    let result = await arranger.follow("zonewright://run/\(run)")

    #expect(result == .ran(.nothingToDo(reason)))
    #expect(await frame() == startFrame)
  }

  @Test("of two layouts whose names differ only in case, the link picks the one written as it is")
  func prefersTheExactName() async throws {
    let other = Layout.halves.copied(named: "work")
    let library = makeLibrary([.threeColumns, Layout.halves.renamed("Work"), other])
    let arranger = Arranger(desktop: desktop, library: library)
    arranger.runsLinkActions = true

    let result = await arranger.follow("zonewright://run/switch-layout?name=work")

    #expect(result == .ran(.done))
    #expect(library.layout(for: DisplayID(rawValue: "left")).id == other.id)
  }

  @Test("a display whose name is a number is picked by that name before the place from the left")
  func prefersTheDisplayName() async throws {
    let displays = try [("7", 0.0), ("1", 3000.0)].map { name, x in
      let area = try ScreenRect(x: x, y: 0, width: 3000, height: 1000)
      return Display(
        id: DisplayID(rawValue: name), name: name, bounds: area, usableArea: area,
        currentSpace: space, spaces: [Space(id: space)])
    }
    desktop.connect(displays)
    arranger.runsLinkActions = true

    let result = await arranger.follow("zonewright://run/move-to-zone?zone=2&display=1")

    #expect(result == .ran(.done))
    #expect(try await frame() == ScreenRect(x: 4000, y: 0, width: 1000, height: 1000))
  }

  @Test("a link that Zonewright does not know is ignored, even with link actions on")
  func ignoresUnknown() async {
    arranger.runsLinkActions = true

    #expect(await arranger.follow("zonewright://settings") == .ignored)
  }

  @Test("a layout link without a display switches where the window in front is")
  func switchesLayout() async {
    arranger.runsLinkActions = true

    let result = await arranger.follow("zonewright://run/switch-layout?name=halves")

    #expect(result == .ran(.done))
    #expect(arranger.library.layout(for: DisplayID(rawValue: "left")).name == "Halves")
    #expect(arranger.library.layout(for: DisplayID(rawValue: "right")).name == "Three columns")
  }

  @Test("with a display named it changes the layout showing there, though the Space has its own")
  func switchesLayoutShowing() async throws {
    arranger.runsLinkActions = true
    let right = DisplayID(rawValue: "right")
    try arranger.library.assign(Layout.halves.id, to: space, on: right)

    let result = await arranger.follow(
      "zonewright://run/switch-layout?name=Three%20columns&display=2")

    #expect(result == .ran(.done))
    #expect(arranger.library.ownLayout(of: space, on: right)?.name == "Three columns")
  }

  @Test("a scene link restores the scene of that name")
  func runsScene() async throws {
    arranger.runsLinkActions = true
    #expect(await arranger.perform(.saveScene("Morning")) == .done)
    desktop.move(window, to: try ScreenRect(x: 0, y: 0, width: 500, height: 500))

    let result = await arranger.follow("zonewright://run/run-scene?name=morning")

    #expect(result == .ran(.done))
    #expect(await frame() == startFrame)
  }

  @Test("opening a link brings Zonewright forward, and the window that was in front still moves")
  func actsOnTheWindowThatWasInFront() async throws {
    arranger.runsLinkActions = true
    desktop.activateOwnApp()

    let result = await arranger.follow("zonewright://run/move-to-zone?zone=1")

    #expect(result == .ran(.done))
    #expect(try await frame() == ScreenRect(x: 0, y: 0, width: 1000, height: 1000))
  }

  @Test("with no access a link says so and moves nothing")
  func reportsMissingAccess() async {
    arranger.runsLinkActions = true
    desktop.setAccess(.none)

    let result = await arranger.follow("zonewright://run/move-to-zone?zone=1")

    #expect(result == .ran(.needsAccess([])))
    #expect(await frame() == startFrame)
  }

  @Test("a link to run something that is not listed is refused")
  func refusesUnlisted() async {
    arranger.runsLinkActions = true

    let result = await arranger.follow("zonewright://run/quit")

    #expect(result == .unusable)
  }

  @Test(
    "links opened one after another run in that order, though one has a display to look up",
    arguments: [
      ("move-to-zone?zone=1&display=1", "move-to-zone?zone=2", 1000.0, 1000.0),
      ("switch-layout?name=Halves&display=1", "move-to-zone?zone=2", 1500, 1500),
    ])
  func keepsTheirOrder(first: String, second: String, x: Double, width: Double) async throws {
    arranger.runsLinkActions = true

    let opened = [first, second].map { run in
      Task { await arranger.follow("zonewright://run/\(run)") }
    }
    for link in opened { #expect(await link.value == .ran(.done)) }

    #expect(try await frame() == ScreenRect(x: x, y: 0, width: width, height: 1000))
  }

  @Test("a link waits its turn while the one before it still hands the front back")
  func keepsTheirOrderWhileTheFrontIsHandedBack() async throws {
    arranger.runsLinkActions = true
    desktop.activateOwnApp()
    desktop.holdHandBack()

    let opened = [1, 2].map { zone in
      Task { await arranger.follow("zonewright://run/move-to-zone?zone=\(zone)") }
    }
    try await Task.sleep(for: .milliseconds(50))
    desktop.letHandBack()
    for link in opened { #expect(await link.value == .ran(.done)) }

    #expect(try await frame() == ScreenRect(x: 1000, y: 0, width: 1000, height: 1000))
  }

  @Test("a link that the next one takes over has nothing to complain of")
  func staysQuietAboutTakeOver() async throws {
    arranger.runsLinkActions = true
    desktop.holdSettling()

    let opened = [1, 2].map { zone in
      Task { await arranger.follow("zonewright://run/move-to-zone?zone=\(zone)") }
    }
    for _ in 0..<2000 where desktop.placementsAsked.count < 2 {
      try await Task.sleep(for: .milliseconds(1))
    }
    desktop.letSettle()

    #expect(await opened[0].value == .ran(.nothingToDo(.superseded)))
    #expect(await opened[1].value == .ran(.done))
    #expect(Outcome.nothingToDo(.superseded).wasTakenOver)
    #expect(Outcome.nothingToDo(.cancelled).wasTakenOver)
    #expect(!Outcome.nothingToDo(.noSuchZone).wasTakenOver)
  }

  @Test("a layout link is offered whether or not link actions are on")
  func offersLayouts() async {
    let result = await arranger.follow("zonewright://layout#2.abc")

    #expect(result == .layout(.failure(.newerVersion)))
  }
}
