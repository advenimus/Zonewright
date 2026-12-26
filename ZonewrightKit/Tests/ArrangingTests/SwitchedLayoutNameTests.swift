import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Observation
import Testing
import ZoneModel

@Suite("The name of a layout shows when it is switched")
@MainActor
struct SwitchedLayoutNameTests {
  @Test("cycling names each layout it comes to, on the display of the focused window")
  func namesEachLayoutCycledTo() async throws {
    let bench = try SpaceBench()
    #expect(await bench.arranger.perform(.moveToZone(1, bench.left.id)) == .done)

    for _ in 1...3 { #expect(await bench.arranger.perform(.cycleLayout) == .done) }

    #expect(bench.announced == ["left: Halves", "left: Main and sidebar", "left: Three columns"])
  }

  @Test("a Space's own layout is named when that is what changed")
  func namesTheLayoutOfTheSpace() async throws {
    let bench = try SpaceBench()
    try bench.library.assign(Layout.mainAndSidebar.id, to: bench.mail, on: bench.main.id)

    #expect(await bench.arranger.perform(.switchLayout(Layout.halves.id, nil)) == .done)

    #expect(bench.announced == ["main: Halves"])
  }

  @Test("a switch that fails or is cancelled names nothing")
  func staysQuietWhenNothingSwitched() async throws {
    let bench = try SpaceBench()

    #expect(
      await bench.arranger.perform(.switchLayout(LayoutID(), nil))
        == .nothingToDo(.noSuchLayout))
    // Cancelled before it can start, as both run on the main actor.
    let cycling = Task { await bench.arranger.perform(.cycleLayout) }
    cycling.cancel()
    #expect(await cycling.value == .nothingToDo(.cancelled))

    #expect(bench.announced.isEmpty)
  }

  @Test("nothing is named in full screen, though the display's layout changes")
  func staysQuietInFullScreen() async throws {
    let bench = try SpaceBench()
    bench.desktop.show(bench.film, on: bench.main.id)

    #expect(await bench.arranger.perform(.showLayout(Layout.halves.id, bench.main.id)) == .done)

    #expect(bench.library.layout(for: bench.main.id) == Layout.halves)
    #expect(bench.announced.isEmpty)
  }

  @Test("not at all once that is turned off, though the layout still changes")
  func canBeTurnedOff() async throws {
    let bench = try SpaceBench()
    bench.arranger.showsLayoutNames = false

    #expect(await bench.arranger.perform(.cycleLayout) == .done)

    #expect(bench.library.layout(for: bench.main.id) == Layout.halves)
    #expect(bench.announced.isEmpty)
  }

  @Test("turning it off or on is noticed by the switch that shows it")
  func tellsWhenTheSettingChanges() throws {
    let bench = try SpaceBench()
    var changes = 0
    withObservationTracking {
      _ = bench.arranger.showsLayoutNames
    } onChange: {
      MainActor.assumeIsolated { changes += 1 }
    }

    bench.arranger.showsLayoutNames = false

    #expect(changes == 1)
  }

  @Test("a layout chosen by shortcut is named, even when it was in use")
  func namesTheLayoutInUse() async throws {
    let bench = try SpaceBench()

    #expect(
      await bench.arranger.perform(.switchLayout(Layout.threeColumns.id, nil)) == .done)

    #expect(bench.announced == ["main: Three columns"])
  }

  @Test("a link or the Shortcuts app names it on the display it asked for")
  func namesTheLayoutOnTheDisplayAskedFor() async throws {
    let bench = try SpaceBench()

    #expect(await bench.arranger.perform(.showLayout(Layout.halves.id, bench.left.id)) == .done)

    #expect(bench.announced == ["left: Halves"])
  }

  @Test("it is named while layouts of Spaces are off, and when Spaces cannot be read")
  func namesWithoutSpaces() async throws {
    let off = try SpaceBench()
    off.arranger.usesSpaceLayouts = false
    let unreadable = try SpaceBench(readable: false)

    #expect(await off.arranger.perform(.cycleLayout) == .done)
    #expect(await unreadable.arranger.perform(.cycleLayout) == .done)

    #expect(off.announced == ["main: Halves"])
    #expect(unreadable.announced == ["main: Halves"])
  }

  @Test("choosing for a display, a Space or a whole display names nothing")
  func staysQuietForChoicesOfADisplayOrSpace() async throws {
    let bench = try SpaceBench()
    let choices: [Command] = [
      .switchLayout(Layout.halves.id, bench.main.id),
      .switchSpaceLayout(Layout.mainAndSidebar.id, bench.mail, bench.main.id),
      .switchWholeDisplay(Layout.halves.id, bench.main.id),
    ]

    for choice in choices {
      #expect(await bench.arranger.perform(choice) == .done, "\(choice)")
    }

    #expect(bench.announced.isEmpty)
  }

  @Test("switching a profile names nothing")
  func staysQuietForProfiles() async throws {
    let bench = try SpaceBench()
    let profile = try bench.library.addProfile(
      named: "Desk", for: [bench.main.id], copyingLayoutsInUse: false)
    try bench.library.assign(Layout.halves.id, to: bench.main.id)

    #expect(await bench.arranger.perform(.activateProfile(profile)) == .done)

    #expect(bench.library.layout(for: bench.main.id) == Layout.threeColumns)
    #expect(bench.announced.isEmpty)
  }

  @Test("it stays named when the display has only just turned to another Space")
  func keepsTheNameAsTheSpaceChanges() async throws {
    let bench = try SpaceBench()
    try await bench.start()
    defer { bench.stop() }
    // Holds back the reading that the news of the Space asks for, until the switch is done.
    let (readings, hasRead) = AsyncStream<Void>.makeStream()
    let (releases, release) = AsyncStream<Void>.makeStream()
    bench.desktop.afterNextSnapshot {
      hasRead.yield()
      for await _ in releases { break }
    }
    bench.desktop.show(bench.code, on: bench.main.id)
    for await _ in readings { break }

    #expect(await bench.arranger.perform(.cycleLayout) == .done)
    release.yield()
    // Events are handled one at a time, so the Space's is over once this one is.
    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.arranger.access == Access.none }

    #expect(bench.announced == ["main: -", "main: Halves"])
  }

  @Test("it stays named when the Space changes while the app in front is slow to answer")
  func keepsTheNameWhileTheAppIsSlow() async throws {
    let bench = try SpaceBench()
    try await bench.start()
    defer { bench.stop() }
    let (readings, hasRead) = AsyncStream<Void>.makeStream()
    let (releases, release) = AsyncStream<Void>.makeStream()
    let (code, main) = (bench.code, bench.main.id)
    bench.desktop.beforeNextFocusAnswer { [desktop = bench.desktop] in
      // Holds back the reading that the news of the Space asks for, until the switch is done.
      desktop.afterNextSnapshot {
        hasRead.yield()
        for await _ in releases { break }
      }
      desktop.show(code, on: main)
      for await _ in readings { break }
    }

    #expect(await bench.arranger.perform(.cycleLayout) == .done)
    release.yield()
    // Events are handled one at a time, so the Space's is over once this one is.
    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.arranger.access == Access.none }

    #expect(bench.announced == ["main: -", "main: Halves"])
  }
}
