import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("The layout of each Space")
@MainActor
struct SpaceLayoutTests {
  @Test("a Space with a layout of its own uses it, and the others that of the display")
  func usesTheLayoutOfTheSpace() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)

    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    #expect(await bench.frame() == (try ScreenRect(x: 400, y: 0, width: 400, height: 800)))
    bench.desktop.show(bench.code, on: bench.main.id)
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    #expect(await bench.frame() == (try ScreenRect(x: 600, y: 0, width: 600, height: 800)))
  }

  @Test("when Spaces cannot be read, the display's layout counts and no Space can be chosen for")
  func fallsBackWhenSpacesAreUnreadable() async throws {
    let bench = try SpaceBench(readable: false)
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)
    try await bench.start()
    defer { bench.stop() }

    #expect(!bench.arranger.canReadSpaces)
    #expect(bench.arranger.spaces(of: bench.main).isEmpty)
    #expect(bench.arranger.currentSpace(of: bench.main) == nil)
    #expect(bench.arranger.layout(for: bench.main) == Layout.threeColumns)
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    #expect(await bench.frame() == (try ScreenRect(x: 400, y: 0, width: 400, height: 800)))
    #expect(
      await bench.arranger.perform(
        .switchSpaceLayout(Layout.halves.id, bench.mail, bench.main.id))
        == .nothingToDo(.noSuchSpace))
  }

  @Test("while layouts of Spaces are off the display's counts, and the choices are kept")
  func canBeTurnedOff() async throws {
    let bench = try SpaceBench()
    try await bench.start()
    defer { bench.stop() }
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)

    bench.arranger.usesSpaceLayouts = false

    #expect(bench.arranger.canReadSpaces)
    #expect(bench.arranger.layout(for: bench.main) == Layout.threeColumns)
    #expect(bench.arranger.spaces(of: bench.main).isEmpty)
    #expect(bench.arranger.currentSpace(of: bench.main) == nil)
    bench.arranger.usesSpaceLayouts = true
    #expect(bench.arranger.layout(for: bench.main) == Layout.halves)
    #expect(bench.arranger.spaces(of: bench.main) == [bench.mail, bench.code])
    #expect(bench.arranger.currentSpace(of: bench.main) == bench.mail)
  }

  @Test("a full-screen Space has no layout, so no zones and nothing to choose")
  func hasNoneInFullScreen() async throws {
    let bench = try SpaceBench()
    try await bench.start()
    defer { bench.stop() }
    let before = await bench.frame()
    try await bench.show(bench.film)

    let shown = bench.arranger.displays[0]
    #expect(bench.arranger.layout(for: shown) == nil)
    #expect(bench.arranger.currentSpace(of: shown) == nil)
    let commands: [Command] = [
      .moveToZone(1, nil), .step(.left), .expand(.left), .shrink(.left), .swap(.left),
      .cycleWindows(.right), .cycleLayout, .switchLayout(Layout.halves.id, nil),
      .snap(bench.window, [Layout.threeColumns.zones[0].id], bench.main.id),
      .switchSpaceLayout(Layout.halves.id, bench.film, bench.main.id),
    ]
    for command in commands {
      #expect(
        await bench.arranger.perform(command) == .nothingToDo(.fullScreenSpace), "\(command)")
    }
    #expect(await bench.frame() == before)
    #expect(bench.library.layout(for: bench.main.id) == Layout.threeColumns)
  }
}

extension SpaceLayoutTests {
  @Test("a Space is given a layout, or that of its display again, and nothing else changes")
  func switchesOneSpace() async throws {
    let bench = try SpaceBench()

    #expect(
      await bench.arranger.perform(
        .switchSpaceLayout(Layout.halves.id, bench.code, bench.main.id)) == .done)

    #expect(bench.library.ownLayout(of: bench.code, on: bench.main.id) == Layout.halves)
    #expect(bench.library.ownLayout(of: bench.mail, on: bench.main.id) == nil)
    #expect(bench.library.layout(for: bench.main.id) == Layout.threeColumns)
    #expect(
      await bench.arranger.perform(.switchSpaceLayout(nil, bench.code, bench.main.id)) == .done)
    #expect(bench.library.ownLayout(of: bench.code, on: bench.main.id) == nil)
  }

  @Test("a layout, Space or display that is not there changes nothing")
  func reportsWhatIsMissing() async throws {
    let bench = try SpaceBench()
    let unplugged = DisplayID(rawValue: "unplugged")

    #expect(
      await bench.arranger.perform(.switchSpaceLayout(LayoutID(), bench.mail, bench.main.id))
        == .nothingToDo(.noSuchLayout))
    #expect(
      await bench.arranger.perform(
        .switchSpaceLayout(Layout.halves.id, bench.chat, bench.main.id))
        == .nothingToDo(.noSuchSpace))
    #expect(
      await bench.arranger.perform(.switchSpaceLayout(Layout.halves.id, bench.mail, unplugged))
        == .nothingToDo(.noSuchDisplay))
  }

  @Test("cycling and switching with nothing named change the layout in use, the Space's or not")
  func changesTheLayoutInUse() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)

    #expect(await bench.arranger.perform(.cycleLayout) == .done)

    #expect(bench.library.ownLayout(of: bench.mail, on: bench.main.id) == Layout.mainAndSidebar)
    #expect(bench.library.layout(for: bench.main.id) == Layout.threeColumns)
    #expect(await bench.arranger.perform(.switchLayout(Layout.threeColumns.id, nil)) == .done)
    #expect(bench.library.ownLayout(of: bench.mail, on: bench.main.id) == Layout.threeColumns)

    bench.desktop.show(bench.code, on: bench.main.id)
    #expect(await bench.arranger.perform(.cycleLayout) == .done)
    #expect(bench.library.layout(for: bench.main.id) == Layout.halves)
    #expect(bench.library.ownLayout(of: bench.code, on: bench.main.id) == nil)
  }

  @Test("switching the layout of a named display is about the display, not its Space")
  func switchesTheDisplay() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)

    #expect(
      await bench.arranger.perform(.switchLayout(Layout.mainAndSidebar.id, bench.main.id))
        == .done)

    #expect(bench.library.layout(for: bench.main.id) == Layout.mainAndSidebar)
    #expect(bench.library.ownLayout(of: bench.mail, on: bench.main.id) == Layout.halves)
  }

  @Test(
    "a choice for the whole display clears its Space in the same change", arguments: [false, true])
  func switchesTheWholeDisplayOnce(alreadyAssigned: Bool) async throws {
    let bench = try SpaceBench()
    let display = bench.main.id
    if alreadyAssigned { try bench.library.assign(Layout.mainAndSidebar.id, to: display) }
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: display)
    var changes = 0
    bench.library.onChange { changes += 1 }

    #expect(
      await bench.arranger.perform(.switchWholeDisplay(Layout.mainAndSidebar.id, display)) == .done)

    #expect(changes == 1)
    #expect(bench.library.layout(for: display) == .mainAndSidebar)
    #expect(bench.library.ownLayout(of: bench.mail, on: display) == nil)
  }

  @Test("a Space whose layout is deleted uses that of the display")
  func fallsBackWhenTheLayoutIsDeleted() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)

    try bench.library.delete(Layout.halves.id)

    #expect(bench.arranger.layout(for: bench.main) == Layout.threeColumns)
  }
}

extension SpaceLayoutTests {
  @Test("the Space whose own layout goes before the display's is known, while there is one")
  func tellsWhichChoiceCounts() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    #expect(bench.arranger.spaceWithOwnLayout(on: bench.main) == nil)

    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)

    #expect(bench.arranger.spaceWithOwnLayout(on: bench.main) == bench.mail)
    #expect(bench.arranger.spaceWithOwnLayout(on: bench.left) == nil)
    bench.arranger.usesSpaceLayouts = false
    #expect(bench.arranger.spaceWithOwnLayout(on: bench.main) == nil)
  }

  @Test("in full screen, the display goes back to its own layout")
  func knowsTheLayoutAfterFullScreen() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)
    #expect(bench.arranger.layoutOutsideFullScreen(on: bench.main) == Layout.halves)
    try await bench.start()
    defer { bench.stop() }

    try await bench.show(bench.film)

    let shown = bench.arranger.displays[0]
    #expect(bench.arranger.layoutOutsideFullScreen(on: shown) == Layout.threeColumns)
  }
}

@Suite("The Spaces that lose their layout when it is deleted")
@MainActor
struct SpaceLossTests {
  /// Halves is chosen for "code" on the main display and "chat" on the left one.
  private func bench(readable: Bool = true) async throws -> SpaceBench {
    let bench = try SpaceBench(readable: readable)
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    try bench.library.assign(Layout.halves.id, to: bench.chat, on: bench.left.id)
    try bench.library.assign(Layout.mainAndSidebar.id, to: bench.mail, on: bench.main.id)
    await bench.arranger.refreshDisplays()
    return bench
  }

  @Test("are those with that layout, also while layouts of Spaces are off")
  func countsWhileOff() async throws {
    let bench = try await bench()
    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 2)

    bench.arranger.usesSpaceLayouts = false

    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 2)
    #expect(bench.arranger.spacesLosing(Layout.mainAndSidebar.id) == 1)
    #expect(bench.arranger.spacesLosing(Layout.threeColumns.id) == 0)
  }

  @Test("are also those of a display that is not connected")
  func countsUnpluggedDisplays() async throws {
    let bench = try await bench()

    bench.desktop.connect([bench.main])
    await bench.arranger.refreshDisplays()

    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 2)
  }

  @Test("are not those removed from a connected display")
  func leavesOutRemovedSpaces() async throws {
    let bench = try await bench()

    bench.desktop.connect([
      Display(
        id: bench.main.id, bounds: bench.main.bounds, usableArea: bench.main.usableArea,
        currentSpace: bench.mail, spaces: [Space(id: bench.mail)]),
      bench.left,
    ])
    await bench.arranger.refreshDisplays()

    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 1)
  }

  @Test("count once when one Space covers all displays")
  func countsASharedSpaceOnce() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.left.id)

    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 0)
    bench.desktop.connect([
      bench.main,
      Display(
        id: bench.left.id, bounds: bench.left.bounds, usableArea: bench.left.usableArea,
        currentSpace: bench.mail, spaces: bench.main.spaces),
    ])
    await bench.arranger.refreshDisplays()

    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 1)
  }

  @Test("are not spoken of when Spaces cannot be read")
  func countsNoneWhenUnreadable() async throws {
    let bench = try await bench(readable: false)

    #expect(bench.arranger.spacesLosing(Layout.halves.id) == 0)
  }
}

/// macOS does not tell when a Space is added or removed, so nobody follows the desktop here.
@Suite("Spaces added and removed in Mission Control")
@MainActor
struct SpaceListTests {
  private let extra = SpaceID(rawValue: "extra")

  private func main(of bench: SpaceBench, with spaces: [SpaceID]) -> Display {
    Display(
      id: bench.main.id, bounds: bench.main.bounds, usableArea: bench.main.usableArea,
      currentSpace: bench.mail, spaces: spaces.map { Space(id: $0) })
  }

  @Test("are known once the displays are read again")
  func readsThemAgain() async throws {
    let bench = try SpaceBench()
    await bench.arranger.refreshDisplays()
    #expect(bench.arranger.displays == [bench.main, bench.left])
    let changed = main(of: bench, with: [bench.mail, extra])

    bench.desktop.connect([changed])
    await bench.arranger.refreshDisplays()

    #expect(bench.arranger.displays == [changed])
    #expect(bench.arranger.spaces(of: changed) == [bench.mail, extra])
  }

  @Test("are known once a layout is chosen for one that is gone")
  func readsThemWhenOneIsGone() async throws {
    let bench = try SpaceBench()
    await bench.arranger.refreshDisplays()
    let changed = main(of: bench, with: [bench.mail])
    bench.desktop.connect([changed])

    #expect(
      await bench.arranger.perform(
        .switchSpaceLayout(Layout.halves.id, bench.code, bench.main.id))
        == .nothingToDo(.noSuchSpace))

    #expect(bench.arranger.displays == [changed])
  }

  @Test("are not forgotten when an earlier reading comes in last")
  func dropsALateReading() async throws {
    let bench = try SpaceBench()
    let changed = main(of: bench, with: [bench.mail, extra])
    bench.desktop.afterNextSnapshot { [desktop = bench.desktop, arranger = bench.arranger] in
      desktop.connect([changed])
      await arranger.refreshDisplays()
    }

    await bench.arranger.refreshDisplays()

    #expect(bench.arranger.displays == [changed])
  }
}

@Suite("The name of a layout shows when the Space changes")
@MainActor
struct LayoutNameTests {
  @Test("on the way to and from a Space with a layout of its own, on the display that changed")
  func namesTheLayout() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    try await bench.start()
    defer { bench.stop() }

    try await bench.show(bench.code)
    #expect(bench.announced == ["main: Halves"])
    try await bench.show(bench.mail)

    #expect(bench.announced == ["main: Halves", "main: Three columns"])
  }

  @Test("but not between Spaces that both use the display's, nor in full screen")
  func staysQuiet() async throws {
    let bench = try SpaceBench()
    try await bench.start()
    defer { bench.stop() }

    try await bench.show(bench.code)
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    try await bench.show(bench.film)

    #expect(bench.announced == ["main: -", "main: -"])
  }

  @Test("not at all once that is turned off, though the layout still changes")
  func canBeTurnedOff() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    bench.arranger.showsLayoutNames = false
    try await bench.start()
    defer { bench.stop() }

    try await bench.show(bench.code)

    #expect(bench.announced == ["main: -"])
    #expect(bench.arranger.layout(for: bench.arranger.displays[0]) == Layout.halves)
  }

  @Test("not while layouts of Spaces are off")
  func staysQuietWhileOff() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.code, on: bench.main.id)
    bench.arranger.usesSpaceLayouts = false
    try await bench.start()
    defer { bench.stop() }

    try await bench.show(bench.code)

    #expect(bench.announced == ["main: -"])
  }

  @Test("nothing is said of news that leaves every display on its Space")
  func ignoresOtherNews() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.halves.id, to: bench.mail, on: bench.main.id)
    try await bench.start()
    defer { bench.stop() }

    bench.desktop.changeSpaces()
    bench.desktop.connect([bench.main])
    try await bench.waitUntil { bench.arranger.displays == [bench.main] }

    #expect(bench.announced.isEmpty)
  }
}
