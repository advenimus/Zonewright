import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Swap with the next zone")
@MainActor
struct SwapTests {
  private let first = [0.0, 30, 500, 900]
  private let second = [500.0, 30, 500, 900]
  private let third = [1000.0, 30, 500, 900]

  /// The focused window is in the first zone.
  private func bench(
    sizing: SimulatedWindow.Sizing = .any, settlingTime: Duration = .zero
  ) async throws -> ZoneBench {
    let bench = try ZoneBench(sizing: sizing, settlingTime: settlingTime)
    _ = await bench.perform(.moveToZone(1, nil))
    return bench
  }

  @Test("the window trades places with the one in the next zone")
  func tradesPlaces() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: second)

    #expect(await bench.perform(.swap(.right)) == .done)

    #expect(try await bench.frame() == ScreenRect(second))
    #expect(try await bench.frame(of: other) == ScreenRect(first))
    #expect(await bench.desktop.focusedWindow() == bench.window)
  }

  @Test("an empty zone is moved into, and at the edge there is nothing to do")
  func movesIntoAnEmptyZone() async throws {
    let bench = try await bench()

    #expect(await bench.perform(.swap(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect(second))
    #expect(await bench.perform(.swap(.up)) == .nothingToDo(.noZoneThatWay))
    #expect(try await bench.frame() == ScreenRect(second))
  }

  @Test("only the front window of the other zone takes part, not those behind or elsewhere")
  func tradesWithTheFrontWindow() async throws {
    let bench = try await bench()
    let behind = try bench.open(20, at: second)
    let front = try bench.open(21, at: second)
    let last = try bench.open(22, at: third)
    let floating = try bench.open(23, at: [600, 200, 300, 200])
    let otherDisplay = try bench.open(24, at: [2000, 0, 500, 900])

    #expect(await bench.perform(.swap(.right)) == .done)

    #expect(try await bench.frame(of: front) == ScreenRect(first))
    #expect(try await bench.frame(of: behind) == ScreenRect(second))
    #expect(try await bench.frame(of: last) == ScreenRect(third))
    #expect(try await bench.frame(of: floating) == ScreenRect([600, 200, 300, 200]))
    #expect(try await bench.frame(of: otherDisplay) == ScreenRect([2000, 0, 500, 900]))
  }

  @Test("a window with a minimum size counts as in the zone it was put in, and both are reported")
  func tradesWithAMinimumSize() async throws {
    let bench = try await bench(sizing: .atLeast(width: 700, height: 400))
    let other = try bench.open(20, at: second, sizing: .atLeast(width: 600, height: 400))

    let own = Placement(window: bench.window, frame: try ScreenRect([500, 30, 700, 900]))
    let theirs = Placement(window: other, frame: try ScreenRect([0, 30, 600, 900]))
    #expect(await bench.perform(.swap(.right)) == .adjusted([own, theirs]))
    #expect(
      await bench.perform(.swap(.left))
        == .adjusted([
          Placement(window: bench.window, frame: try ScreenRect([0, 30, 700, 900])),
          Placement(window: other, frame: try ScreenRect([500, 30, 600, 900])),
        ]))
  }

  @Test("both windows can be restored")
  func keepsBothFreeFrames() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: [900, 200, 400, 300])
    bench.desktop.click(other)
    await bench.setUp(.moveToZone(2, nil), .swap(.left), .swap(.right))

    await bench.setUp(.position(.restoreLast))
    #expect(try await bench.frame(of: other) == ScreenRect([900, 200, 400, 300]))
    bench.desktop.click(bench.window)
    await bench.setUp(.position(.restoreLast))
    #expect(await bench.frame() == bench.free)
  }

  @Test("when the other window cannot be moved, both stay where they were")
  func staysWhenTheOtherRefuses() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: second, quirk: .refuses)

    #expect(await bench.perform(.swap(.right)) == .refused(.windowRefused))

    #expect(try await bench.frame() == ScreenRect(first))
    #expect(try await bench.frame(of: other) == ScreenRect(second))
    await bench.setUp(.position(.restoreLast))
    #expect(await bench.frame() == bench.free)
  }

  @Test("a window that a later command has moved on does not go back when the other refuses")
  func movesOnThoughTheOtherRefuses() async throws {
    let bench = try await bench()
    try bench.open(20, at: second, quirk: .refuses)
    bench.desktop.holdSettling()
    let asked = bench.desktop.placementsAsked.count
    let swap = Task { await bench.perform(.swap(.right)) }
    let step = Task { await bench.perform(.step(.right)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count == asked + 3 }
    bench.desktop.letSettle()

    _ = await swap.value
    #expect(await step.value == .done)
    #expect(try await bench.frame() == ScreenRect(third))
  }

  @Test("without access to the other window's app it asks for it, and both stay")
  func asksForTheOtherApp() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: second)
    bench.desktop.setAccess(.apps([bench.editor]))
    let app = AppID(rawValue: "com.example.other")

    #expect(await bench.perform(.swap(.right)) == .needsAccess([app]))

    #expect(bench.arranger.accessRequest == .app(app))
    #expect(try await bench.frame() == ScreenRect(first))
    #expect(try await bench.frame(of: other) == ScreenRect(second))
  }

  @Test("without access to either app it asks for the focused window's first, then for the other")
  func asksForOneAppAtATime() async throws {
    let bench = try await bench()
    try bench.open(20, at: second)
    let app = AppID(rawValue: "com.example.other")
    bench.desktop.setAccess(.apps([]))

    #expect(await bench.perform(.swap(.right)) == .needsAccess([bench.editor]))
    #expect(bench.arranger.accessRequest == .app(bench.editor))

    bench.desktop.setAccess(.apps([bench.editor]))
    #expect(await bench.perform(.swap(.right)) == .needsAccess([app]))
    #expect(bench.arranger.accessRequest == .app(app))
  }

  @Test("when the other window closes just then, its zone is still taken")
  func takesTheZoneOfAClosedWindow() async throws {
    let bench = try await bench()
    try bench.open(20, at: second, quirk: .closesWhenPlaced)

    #expect(await bench.perform(.swap(.right)) == .done)
    #expect(try await bench.frame() == ScreenRect(second))
  }

  @Test("a step right after a swap has the last word, and the other window still trades")
  func stepsRightAfter() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: second)
    bench.desktop.holdSettling()
    let asked = bench.desktop.placementsAsked.count
    let swap = Task { await bench.perform(.swap(.right)) }
    let step = Task { await bench.perform(.step(.right)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count == asked + 3 }
    bench.desktop.letSettle()

    #expect(await swap.value == .nothingToDo(.superseded))
    #expect(await step.value == .done)
    #expect(try await bench.frame() == ScreenRect(third))
    #expect(try await bench.frame(of: other) == ScreenRect(first))
  }

  @Test("a quick swap back leaves both where they were when the other window cannot be moved")
  func swapsBackBeforeARefusalIsKnown() async throws {
    let bench = try await bench(settlingTime: .milliseconds(50))
    let other = try bench.open(20, at: second)
    bench.desktop.setAccess(.apps([bench.editor]))

    let there = Task { await bench.perform(.swap(.right)) }
    let back = Task { await bench.perform(.swap(.left)) }

    #expect(await there.value == .needsAccess([AppID(rawValue: "com.example.other")]))
    #expect(await back.value == .nothingToDo(.noZoneThatWay))
    #expect(try await bench.frame() == ScreenRect(first))
    #expect(try await bench.frame(of: other) == ScreenRect(second))
  }

  @Test("a quick second swap does not send a third window to where the other one still is")
  func swapsOnBeforeARefusalIsKnown() async throws {
    let bench = try await bench(settlingTime: .milliseconds(50))
    let other = try bench.open(20, at: second, quirk: .refuses)
    let last = try bench.open(21, at: third)

    let swaps = [1, 2].map { _ in Task { await bench.perform(.swap(.right)) } }

    for swap in swaps { #expect(await swap.value == .refused(.windowRefused)) }
    #expect(try await bench.frame() == ScreenRect(first))
    #expect(try await bench.frame(of: other) == ScreenRect(second))
    #expect(try await bench.frame(of: last) == ScreenRect(third))
  }

  @Test("a zone does not count as empty while the window in it has only been asked to leave")
  func waitsForAnEarlierStep() async throws {
    let bench = try await bench(settlingTime: .milliseconds(50))
    let other = try bench.open(20, at: second, quirk: .refuses)
    bench.desktop.click(other)
    let asked = bench.desktop.placementsAsked.count
    let step = Task { await bench.perform(.step(.right)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count > asked }
    bench.desktop.click(bench.window)

    #expect(await bench.perform(.swap(.right)) == .refused(.windowRefused))

    #expect(await step.value == .refused(.windowRefused))
    #expect(try await bench.frame() == ScreenRect(first))
    #expect(try await bench.frame(of: other) == ScreenRect(second))
  }

  @Test("quick swaps carry a window along, one zone for each")
  func swapsTwiceInARow() async throws {
    let bench = try await bench(settlingTime: .milliseconds(50))
    let other = try bench.open(20, at: second)
    let last = try bench.open(21, at: third)

    let swaps = [1, 2].map { _ in Task { await bench.perform(.swap(.right)) } }

    for swap in swaps { #expect(await swap.value == .done) }
    #expect(try await bench.frame() == ScreenRect(third))
    #expect(try await bench.frame(of: other) == ScreenRect(first))
    #expect(try await bench.frame(of: last) == ScreenRect(second))
  }

  @Test("when one window refuses and the other closes, the closed one is asked nothing more")
  func asksAClosedWindowNothingMore() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: second, quirk: .closesWhenPlaced)
    bench.desktop.stopResponding(bench.editor)

    #expect(await bench.perform(.swap(.right)) == .refused(.windowRefused))

    #expect(bench.desktop.placementsAsked.count { $0.window == other } == 1)
    #expect(try await bench.frame() == ScreenRect(first))
  }

  @Test("a swap cancelled while it waits for an earlier command moves nothing")
  func canBeCancelledWhileItWaits() async throws {
    let bench = try await bench()
    let other = try bench.open(20, at: third)
    bench.desktop.holdSettling()
    let asked = bench.desktop.placementsAsked.count
    let step = Task { await bench.perform(.step(.right)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count > asked }

    let swap = Task { await bench.perform(.swap(.right)) }
    swap.cancel()
    #expect(await swap.value == .nothingToDo(.cancelled))
    bench.desktop.letSettle()

    #expect(await step.value == .done)
    #expect(try await bench.frame() == ScreenRect(second))
    #expect(try await bench.frame(of: other) == ScreenRect(third))
  }
}
