import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Display profiles switch when the displays change")
@MainActor
struct ProfileSwitchTests {
  @Test("to the most specific profile whose displays are all connected")
  func activatesTheMostSpecific() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    let all = try bench.add("All three", for: [bench.laptop, bench.monitor, bench.side])
    try await bench.start(with: [bench.laptop])
    #expect(bench.library.activeProfile == .default)

    try await bench.connect([bench.laptop, bench.monitor])
    #expect(bench.library.activeProfile == desk)

    try await bench.connect([bench.laptop, bench.monitor, bench.side])
    #expect(bench.library.activeProfile == all)

    // The lid closes: neither profile has all its displays.
    try await bench.connect([bench.monitor, bench.side])
    #expect(bench.library.activeProfile == .default)
  }

  @Test("among equals to the newest, unless one of them is in use")
  func keepsTheCurrentOneOnATie() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let older = try bench.add("Writing", for: [bench.laptop, bench.monitor])
    let newer = try bench.add("Coding", for: [bench.laptop, bench.monitor])
    try await bench.start(with: [bench.laptop, bench.monitor])
    #expect(bench.library.activeProfile == newer)

    #expect(await bench.arranger.perform(.activateProfile(older)) == .done)
    try await bench.connect([bench.laptop, bench.monitor, bench.side])

    #expect(bench.library.activeProfile == older)
  }

  @Test("only once displays that come back one at a time have settled")
  func waitsForDisplaysToSettle() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    _ = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    let all = try bench.add("All three", for: [bench.laptop, bench.monitor, bench.side])
    var switches: [Outcome] = []
    bench.arranger.onProfileSwitch = { switches.append($0) }
    try await bench.start(with: [bench.laptop])

    try await bench.change(to: [bench.laptop, bench.monitor])
    try await bench.change(to: [bench.laptop, bench.monitor, bench.side])
    #expect(bench.library.activeProfile == .default)
    // The wait that the first change started runs out, and it no longer counts.
    try await bench.settleOldestWait()
    #expect(bench.library.activeProfile == .default)
    try await bench.settle()

    #expect(bench.library.activeProfile == all)
    #expect(switches == [.done])
  }

  @Test("not when the same displays are back, or only their size changed, or all are asleep")
  func keepsAChoiceMadeByHand() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    _ = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    try await bench.start(with: [bench.laptop, bench.monitor])
    #expect(await bench.arranger.perform(.activateProfile(.default)) == .done)
    // On already, so this turns nothing on.
    bench.arranger.switchesProfiles = true

    try await bench.change(to: [bench.laptop])
    try await bench.connect([bench.laptop, bench.monitor])
    #expect(bench.library.activeProfile == .default)

    try await bench.connect([])
    try await bench.connect([bench.laptop, try bench.resized(bench.monitor)])
    #expect(bench.library.activeProfile == .default)
  }

  @Test("not while all displays are asleep, though the built-in profile fits none at all")
  func staysWhileAsleep() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    var switches: [Outcome] = []
    bench.arranger.onProfileSwitch = { switches.append($0) }
    try await bench.start(with: [bench.laptop, bench.monitor])

    try await bench.connect([])

    #expect(bench.library.activeProfile == desk)
    #expect(switches == [.done])
  }

  @Test("not at the next start of the app, unless other displays are connected by then")
  func keepsAChoiceOverARestart() async throws {
    let folder = newLibraryFolder()
    let first = try ProfileBench(folder: folder)
    let desk = try first.add("Desk", for: [first.laptop, first.monitor])
    try await first.start(with: [first.laptop, first.monitor])
    #expect(await first.arranger.perform(.activateProfile(.default)) == .done)
    first.stop()

    let same = try ProfileBench(folder: folder)
    try await same.start(with: [same.laptop, same.monitor])
    #expect(same.library.activeProfile == .default)
    same.stop()

    let alone = try ProfileBench(folder: folder)
    try await alone.start(with: [alone.laptop])
    alone.stop()

    let docked = try ProfileBench(folder: folder)
    defer { docked.stop() }
    try await docked.start(with: [docked.laptop, docked.monitor])
    #expect(docked.library.activeProfile == desk)
  }

  @Test("a failed choice by hand leaves the automatic switch pending")
  func stillSwitchesAfterAMissingChoice() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    let gone = try bench.removed()
    try await bench.start(with: [bench.laptop])

    try await bench.change(to: [bench.laptop, bench.monitor])
    #expect(await bench.arranger.perform(.activateProfile(gone)) == .nothingToDo(.noSuchProfile))
    try await bench.settle()

    #expect(bench.library.activeProfile == desk)
  }

  @Test("not over a choice made while they were still settling")
  func keepsAChoiceMadeWhileSettling() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    _ = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    try await bench.start(with: [bench.laptop])

    try await bench.change(to: [bench.laptop, bench.monitor])
    #expect(await bench.arranger.perform(.activateProfile(.default)) == .done)
    try await bench.settle()

    #expect(bench.library.activeProfile == .default)
  }

  @Test("not over a choice made just after the start, when a new resolution follows")
  func keepsAChoiceMadeAtTheStart() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    _ = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    try await bench.follow([bench.laptop, bench.monitor])
    #expect(await bench.arranger.perform(.activateProfile(.default)) == .done)

    try await bench.connect([bench.laptop, try bench.resized(bench.monitor)])

    #expect(bench.library.activeProfile == .default)
  }

  @Test("not while switching by itself is off")
  func staysWhenOff() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    bench.arranger.switchesProfiles = false
    try await bench.start(with: [bench.laptop])

    try await bench.connect([bench.laptop, bench.monitor])
    #expect(bench.library.activeProfile == .default)
    // Nor does deleting the one in use pick the best fit.
    let spare = try bench.add("Spare", for: [bench.laptop])
    #expect(await bench.arranger.perform(.activateProfile(spare)) == .done)
    try bench.arranger.deleteProfile(spare)
    #expect(bench.library.activeProfile == .default)

    bench.arranger.switchesProfiles = true
    try await bench.connect([bench.laptop, bench.monitor, bench.side])
    #expect(bench.library.activeProfile == desk)
  }

  @Test("to the best fit, the newest of equals, when the one in use is deleted")
  func picksAgainWhenTheOneInUseIsDeleted() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let writing = try bench.add("Writing", for: [bench.laptop, bench.monitor])
    let coding = try bench.add("Coding", for: [bench.laptop, bench.monitor])
    let spare = try bench.add("Spare", for: [bench.laptop, bench.monitor])
    try await bench.start(with: [bench.laptop, bench.monitor])
    #expect(bench.library.activeProfile == spare)
    // Without the built-in one, the library on its own would fall back to the oldest.
    try bench.arranger.deleteProfile(.default)

    try bench.arranger.deleteProfile(spare)
    #expect(bench.library.activeProfile == coding)

    // One that is not in use takes no choice away.
    #expect(await bench.arranger.perform(.activateProfile(writing)) == .done)
    try bench.arranger.deleteProfile(coding)
    #expect(bench.library.activeProfile == writing)
  }

  @Test("not when a profile that is not in use is deleted, though another fits better")
  func keepsAChoiceWhenAnotherProfileIsDeleted() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    _ = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    let spare = try bench.add("Spare", for: [bench.laptop])
    try await bench.start(with: [bench.laptop, bench.monitor])
    #expect(await bench.arranger.perform(.activateProfile(.default)) == .done)

    try bench.arranger.deleteProfile(spare)

    #expect(bench.library.activeProfile == .default)
  }

  @Test("at once when the one chosen while displays were still settling is deleted")
  func stopsWaitingForDisplaysAfterAChoiceByHand() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    let spare = try bench.add("Spare", for: [bench.laptop])
    try await bench.start(with: [bench.laptop])
    try await bench.change(to: [bench.laptop, bench.monitor])
    #expect(await bench.arranger.perform(.activateProfile(spare)) == .done)

    try bench.arranger.deleteProfile(spare)

    #expect(bench.library.activeProfile == desk)
  }

  @Test("to the best fit as soon as switching is turned on again")
  func picksWhenTurnedOn() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    bench.arranger.switchesProfiles = false
    try await bench.start(with: [bench.laptop, bench.monitor])
    #expect(bench.library.activeProfile == .default)

    bench.arranger.switchesProfiles = true

    #expect(bench.library.activeProfile == desk)
  }

  @Test("once they settle, when switching is turned on while they are still changing")
  func waitsWhenTurnedOnWhileSettling() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    _ = try bench.add("Lid", for: [bench.laptop])
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    bench.arranger.switchesProfiles = false
    try await bench.start(with: [bench.laptop, bench.monitor])

    // The monitor is gone for a moment.
    try await bench.change(to: [bench.laptop])
    bench.arranger.switchesProfiles = true
    #expect(bench.library.activeProfile == .default)
    try await bench.connect([bench.laptop, bench.monitor])

    #expect(bench.library.activeProfile == desk)
  }

  @Test("by hand, which gives each display the layout the profile has for it")
  func activatesByHand() async throws {
    let bench = try ProfileBench()
    defer { bench.stop() }
    try bench.library.assign(Layout.halves.id, to: bench.laptop.id)
    let empty = try bench.add("Plain", for: [bench.laptop], empty: true)

    #expect(await bench.arranger.perform(.activateProfile(empty)) == .done)
    #expect(bench.library.layout(for: bench.laptop.id) == Layout.threeColumns)
    #expect(await bench.arranger.perform(.activateProfile(.default)) == .done)
    #expect(bench.library.layout(for: bench.laptop.id) == Layout.halves)

    let gone = await bench.arranger.perform(.activateProfile(try bench.removed()))
    #expect(gone == .nothingToDo(.noSuchProfile))
  }
}
