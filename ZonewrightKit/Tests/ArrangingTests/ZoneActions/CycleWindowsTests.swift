import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Cycle through the windows of a zone")
@MainActor
struct CycleWindowsTests {
  private let zone = [500.0, 30, 500, 900]

  /// The focused window, number 10, is in the middle zone.
  private func bench() async throws -> ZoneBench {
    let bench = try ZoneBench()
    await bench.setUp(.moveToZone(2, nil))
    return bench
  }

  /// The numbers of the windows that get focus, one for each command.
  private func focused(after commands: [Command], on bench: ZoneBench) async -> [UInt32?] {
    var focused: [UInt32?] = []
    for command in commands {
      #expect(await bench.perform(command) == .done)
      focused.append(await bench.desktop.focusedWindow()?.rawValue)
    }
    return focused
  }

  @Test("each window of the zone gets focus in turn, though focus brings it to the front")
  func goesRound() async throws {
    let bench = try await bench()
    try bench.open(30, at: zone)
    try bench.open(20, at: zone)

    let forward = Command.cycleWindows(.right)
    #expect(
      await focused(after: [forward, forward, forward, forward], on: bench) == [20, 30, 10, 20])
    let back = Command.cycleWindows(.left)
    #expect(await focused(after: [back, back, back], on: bench) == [10, 30, 20])
  }

  @Test("down goes on as right does, and up goes back as left does")
  func acceptsUpAndDown() async throws {
    let bench = try await bench()
    try bench.open(20, at: zone)
    try bench.open(30, at: zone)

    #expect(await focused(after: [.cycleWindows(.down)], on: bench) == [20])
    #expect(await focused(after: [.cycleWindows(.up), .cycleWindows(.up)], on: bench) == [10, 30])
  }

  @Test("windows elsewhere are left out")
  func staysInTheZone() async throws {
    let bench = try await bench()
    try bench.open(20, at: [1000, 30, 500, 900])
    try bench.open(21, at: [500, 30, 1000, 900])
    try bench.open(22, at: [600, 100, 300, 300])
    try bench.open(23, at: [2000, 0, 500, 900])
    let hidden = try bench.open(24, at: zone)
    bench.desktop.hide(hidden)

    #expect(await bench.perform(.cycleWindows(.right)) == .nothingToDo(.noOtherWindow))
    #expect(await bench.desktop.focusedWindow() == bench.window)
  }

  @Test("a window that is larger than the zone it was put in is among them")
  func countsAMinimumSize() async throws {
    let bench = try await bench()
    let other = try bench.open(
      20, at: [900, 200, 700, 300], sizing: .atLeast(width: 700, height: 300))
    bench.desktop.click(other)
    _ = await bench.perform(.moveToZone(2, nil))

    #expect(await focused(after: [.cycleWindows(.right)], on: bench) == [10])
    #expect(await focused(after: [.cycleWindows(.right)], on: bench) == [20])
  }

  @Test("a window in no zone has none to share it with")
  func needsAZone() async throws {
    let bench = try ZoneBench()
    try bench.open(20, at: [100, 100, 800, 600])

    #expect(await bench.perform(.cycleWindows(.right)) == .nothingToDo(.notInZone))
  }

  @Test("without access to the next window's app it asks for it")
  func asksForTheApp() async throws {
    let bench = try await bench()
    try bench.open(20, at: zone)
    bench.desktop.setAccess(.apps([bench.editor]))
    let app = AppID(rawValue: "com.example.other")

    #expect(await bench.perform(.cycleWindows(.right)) == .needsAccess([app]))

    #expect(bench.arranger.accessRequest == .app(app))
    #expect(await bench.desktop.focusedWindow() == bench.window)
  }

  @Test("a window that has just been told to go into a zone is already in it")
  func countsAWindowOnItsWay() async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    try bench.open(20, at: zone)
    bench.desktop.holdSettling()
    let move = Task { await bench.perform(.moveToZone(2, nil)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count == 1 }

    #expect(await focused(after: [.cycleWindows(.right)], on: bench) == [20])

    bench.desktop.letSettle()
    #expect(await move.value == .done)
  }
}
