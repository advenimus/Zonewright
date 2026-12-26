import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// Windows here settle only when the test lets them, so a command that waited for that would never
/// get its turn. A window that moves late has its new size at once but is still in its old place.
@Suite("Commands given before the last one is confirmed")
@MainActor
struct QuickCommandTests {
  /// Gives commands one after the other, each as soon as the one before has asked the window.
  private func press(_ commands: [Command], on bench: ZoneBench) async throws -> [Task<
    Outcome, Never
  >] {
    var given: [Task<Outcome, Never>] = []
    for command in commands {
      let asked = bench.desktop.placementsAsked.count
      given.append(Task { await bench.perform(command) })
      try await bench.waitUntil { bench.desktop.placementsAsked.count > asked }
    }
    return given
  }

  private func outcomes(of given: [Task<Outcome, Never>]) async -> [Outcome] {
    var outcomes: [Outcome] = []
    for command in given { outcomes.append(await command.value) }
    return outcomes
  }

  @Test("five quick steps each start at once, from the zone the last one asked for")
  func stepsWithoutWaiting() async throws {
    let bench = try ZoneBench(layout: .columns(6), quirk: .movesLate)
    await bench.setUp(.moveToZone(1, nil))
    bench.desktop.holdSettling()

    let given = try await press(Array(repeating: .step(.right), count: 5), on: bench)

    #expect(
      bench.desktop.placementsAsked.suffix(5).map(\.frame.x) == [250, 500, 750, 1000, 1250])
    #expect(try await bench.frame() == ScreenRect([0, 30, 250, 900]))
    bench.desktop.letSettle()
    #expect(
      await outcomes(of: given)
        == Array(repeating: .nothingToDo(.superseded), count: 4) + [.done])
    #expect(try await bench.frame() == ScreenRect([1250, 30, 250, 900]))
  }

  @Test("a command cancelled before its turn leaves the window for the next one")
  func skipsACancelledMove() async throws {
    let bench = try ZoneBench()
    let move = Task { await bench.perform(.moveToZone(1, nil)) }
    move.cancel()

    #expect(await move.value == .nothingToDo(.cancelled))
    #expect(bench.desktop.placementsAsked.isEmpty)
    #expect(await bench.perform(.moveToZone(2, nil)) == .done)
    #expect(try await bench.frame() == ScreenRect([500, 30, 500, 900]))
  }

  @Test("commands given all at once still run in the order given")
  func keepsTheOrder() async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    let commands = [
      Command.moveToZone(1, nil), .expand(.right), .step(.right), .expand(.right), .shrink(.left),
    ]

    let given = commands.map { command in Task { await bench.perform(command) } }

    #expect(await given.last?.value == .done)
    let asked = [
      [0.0, 30, 500, 900], [0, 30, 1000, 900], [500, 30, 500, 900], [500, 30, 1000, 900],
    ]
    let last = [1000.0, 30, 500, 900]
    #expect(
      bench.desktop.placementsAsked.map(\.frame) == (try (asked + [last]).map(ScreenRect.init)))
    #expect(try await bench.frame() == ScreenRect(last))
  }

  @Test("the free frame survives quick commands", arguments: [false, true])
  func keepsTheFreeFrame(restoresAtOnce: Bool) async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    bench.desktop.holdSettling()
    let given = try await press([.moveToZone(1, nil), .step(.right), .expand(.right)], on: bench)
    if !restoresAtOnce {
      bench.desktop.letSettle()
      #expect(await given.last?.value == .done)
      bench.desktop.holdSettling()
    }

    let restoring = try await press([.position(.restoreLast)], on: bench)
    bench.desktop.letSettle()

    #expect(await outcomes(of: restoring) == [.done])
    #expect(await bench.frame() == bench.free)
    #expect(await bench.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("a window moved again while it is being restored goes back to the same frame")
  func keepsTheFreeFrameAfterAnInterruptedRestore() async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    await bench.setUp(.moveToZone(2, nil))
    bench.desktop.holdSettling()
    let given = try await press([.position(.restoreLast), .moveToZone(3, nil)], on: bench)
    bench.desktop.letSettle()
    #expect(await outcomes(of: given) == [.nothingToDo(.superseded), .done])

    #expect(await bench.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.free)
  }

  @Test("the free frame survives when the last of the commands is refused")
  func keepsTheFreeFrameWhenRefused() async throws {
    let bench = try ZoneBench()
    bench.desktop.holdSettling()
    let first = try await press([.moveToZone(1, nil)], on: bench)
    bench.desktop.setAccess(.apps([]))
    let second = try await press([.step(.right)], on: bench)
    bench.desktop.letSettle()
    #expect(await outcomes(of: first) == [.nothingToDo(.superseded)])
    #expect(await outcomes(of: second) == [.needsAccess([bench.editor])])
    #expect(try await bench.frame() == ScreenRect([0, 30, 500, 900]))

    bench.desktop.setAccess(.allApps)

    #expect(await bench.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.free)
  }

  @Test("a window still on its way when the next command is refused counts from where it arrives")
  func waitsForTheEarlierMoveWhenRefused() async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    bench.desktop.holdSettling()
    let first = try await press([.moveToZone(1, nil)], on: bench)
    bench.desktop.setAccess(.apps([]))
    let second = try await press([.step(.right)], on: bench)
    bench.desktop.letSettle()
    #expect(await outcomes(of: first) == [.nothingToDo(.superseded)])
    #expect(await outcomes(of: second) == [.needsAccess([bench.editor])])
    let zone = try ScreenRect([0, 30, 500, 900])
    try await bench.waitUntil { await bench.frame() == zone }

    bench.desktop.setAccess(.allApps)

    #expect(await bench.perform(.step(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect([500, 30, 500, 900]))
    #expect(await bench.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.free)
  }

  @Test("a window that refused every quick command has nothing to restore")
  func remembersNothingOfRefusedCommands() async throws {
    let bench = try ZoneBench(quirk: .refuses)
    bench.desktop.holdSettling()
    let given = try await press([.moveToZone(1, nil), .step(.right)], on: bench)
    bench.desktop.letSettle()
    #expect(await given.last?.value == .refused(.windowRefused))

    #expect(await bench.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("a window that refused every quick command is still in the zone it was put in before")
  func keepsTheZoneAfterRefusedCommands() async throws {
    // Covers two zones, so only what it was asked to take tells which one it is in.
    let sizing = SimulatedWindow.Sizing.atLeast(width: 1100, height: 400)
    let bench = try ZoneBench(sizing: sizing)
    _ = await bench.perform(.moveToZone(1, nil))
    bench.desktop.stopResponding(bench.editor)
    bench.desktop.holdSettling()
    let given = try await press([.step(.right), .step(.right)], on: bench)
    bench.desktop.letSettle()
    #expect(await given.last?.value == .refused(.windowRefused))

    let frame = try #require(await bench.frame())
    bench.desktop.open([
      SimulatedWindow(id: bench.window, app: bench.editor, frame: frame, sizing: sizing)
    ])

    #expect(await bench.perform(.step(.left)) == .nothingToDo(.noZoneThatWay))
  }

  @Test(
    "a window that arrives while the next command looks at the desktop is seen where it arrived")
  func looksAgainWhenAWindowArrives() async throws {
    let bench = try ZoneBench(layout: .columns(6), quirk: .movesLate)
    await bench.setUp(.moveToZone(1, nil))
    bench.desktop.holdSettling()
    let first = try await press([.moveToZone(4, nil)], on: bench)
    // The snapshot has been taken by now, with the window still in its old place.
    bench.desktop.afterNextSnapshot {
      bench.desktop.letSettle()
      _ = await first[0].value
    }

    #expect(await bench.perform(.step(.right)) == .done)

    #expect(try await bench.frame() == ScreenRect([1000, 30, 250, 900]))
  }

  @Test("a window on its way counts as in the zones it was asked to take, not those it was in")
  func shrinksRightAfterExpanding() async throws {
    // As tall as two zones, so one zone and both of a column give it the same frame.
    let bench = try ZoneBench(layout: .grid(), sizing: .atLeast(width: 400, height: 900))
    let tall = Placement(window: bench.window, frame: try ScreenRect([0, 30, 750, 900]))
    #expect(await bench.perform(.moveToZone(1, nil)) == .adjusted([tall]))
    bench.desktop.holdSettling()
    let given = try await press([.expand(.down), .shrink(.up)], on: bench)
    bench.desktop.letSettle()

    #expect(await outcomes(of: given) == [.nothingToDo(.superseded), .adjusted([tall])])
    #expect(try bench.desktop.placementsAsked.last?.frame == ScreenRect([0, 480, 750, 450]))
  }

  @Test("another window can be moved meanwhile, and both are confirmed")
  func movesAnotherWindow() async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    let other = try bench.open(20, at: [900, 100, 300, 300], quirk: .movesLate)
    bench.desktop.holdSettling()
    var given = try await press([.moveToZone(1, nil)], on: bench)
    bench.desktop.click(other)
    given += try await press([.moveToZone(3, nil)], on: bench)
    bench.desktop.letSettle()

    #expect(await outcomes(of: given) == [.done, .done])
    #expect(try await bench.frame() == ScreenRect([0, 30, 500, 900]))
    #expect(try await bench.frame(of: other) == ScreenRect([1000, 30, 500, 900]))
  }

  @Test("quick halves give one size after the other")
  func cyclesHalves() async throws {
    let bench = try ZoneBench(quirk: .movesLate)
    bench.desktop.holdSettling()
    let given = try await press(Array(repeating: .position(.leftHalf), count: 3), on: bench)
    bench.desktop.letSettle()

    #expect(await given.last?.value == .done)
    #expect(bench.desktop.placementsAsked.map(\.frame.width) == [750, 500, 1000])
  }

  @Test("a half that is refused after a quick one counts as not given")
  func keepsItsPlaceInTheHalves() async throws {
    let bench = try ZoneBench()
    bench.desktop.holdSettling()
    let first = try await press([.position(.leftHalf)], on: bench)
    bench.desktop.setAccess(.apps([]))
    let second = try await press([.position(.leftHalf)], on: bench)
    bench.desktop.letSettle()
    _ = await outcomes(of: first + second)
    bench.desktop.setAccess(.allApps)

    #expect(await bench.perform(.position(.leftHalf)) == .done)
    #expect(try await bench.frame() == ScreenRect([0, 30, 500, 900]))
  }

  @Test("quick steps smaller keep the middle, also past the smallest size the window takes")
  func shrinksAroundTheMiddle() async throws {
    let bench = try ZoneBench(
      frame: [350, 180, 800, 600], sizing: .atLeast(width: 600, height: 400), quirk: .movesLate)
    bench.desktop.holdSettling()
    let given = try await press(Array(repeating: .position(.smaller), count: 3), on: bench)
    bench.desktop.letSettle()

    let taken = try ScreenRect([450, 280, 600, 400])
    let placed = Placement(window: bench.window, frame: taken)
    #expect(await given.last?.value == .adjusted([placed]))
    #expect(await bench.frame() == taken)
    #expect(await bench.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.free)
  }

  @Test("a window put back around its middle can be moved on before that is confirmed")
  func movesOnFromACorrection() async throws {
    let bench = try ZoneBench(
      frame: [350, 180, 800, 600], sizing: .atLeast(width: 800, height: 400))
    let (outcomes, outcome) = AsyncStream.makeStream(of: Outcome.self)
    bench.desktop.afterNextPlacement {
      // Runs while the window is being put back around its middle.
      bench.desktop.afterNextPlacement { outcome.yield(await bench.perform(.step(.right))) }
    }

    #expect(await bench.perform(.position(.smaller)) == .nothingToDo(.superseded))

    let expected = Placement(window: bench.window, frame: try ScreenRect([500, 30, 800, 900]))
    var last = outcomes.makeAsyncIterator()
    #expect(await last.next() == .adjusted([expected]))
    #expect(await bench.frame() == expected.frame)
    #expect(bench.desktop.placementsAsked.count == 3)
  }
}
