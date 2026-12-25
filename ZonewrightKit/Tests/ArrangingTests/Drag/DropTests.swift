import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Drop a dragged window")
@MainActor
struct DropTests {
  @Test("an app that finishes its own move late does not put the window back")
  func waitsForTheAppToFinish() async throws {
    let bench = try DragBench(quirk: .finishesMoveLate)
    try await bench.start()

    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("a window that is still moving after the button is let go is placed once it stands still")
  func waitsForTheWindowToStandStill() async throws {
    let bench = try DragBench(quirk: .slidesAfterRelease, lateness: 12)
    try await bench.start()

    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("the window lands in the zone where the button is let go, not the last one passed")
  func dropsWhereTheButtonIsLetGo() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(1200, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 1000, y: 30, width: 500, height: 900))
  }

  @Test("the window is not snapped when the snap key is let go before the button")
  func needsTheSnapKeyAtTheEnd() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("the window is placed once, so a move right after it is left alone")
  func placesOnce() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))

    let chosen = try ScreenRect(x: 40, y: 50, width: 640, height: 480)
    bench.desktop.move(bench.window, to: chosen)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == chosen)
  }

  @Test("a window picked up again right after a drop is not placed under the person's hand")
  func leavesAWindowThatIsHeldAgain() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.press(700, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("a window picked up again is left alone even when another was dropped meanwhile")
  func leavesAWindowThatIsHeldAgainAfterAnotherDrop() async throws {
    let bench = try DragBench(quirk: .slidesAfterRelease, lateness: 30)
    let small = try bench.openSmallWindow()
    try await bench.start()
    try await bench.press(300, 110)
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    try await bench.press(74, 46)
    try await bench.drag(200, 400, holding: .shift)
    try await bench.release(200, 400, holding: .shift)

    try await bench.press(900, 600)

    let firstZone = try ScreenRect(x: 0, y: 30, width: 500, height: 900)
    try await bench.waitUntil { await bench.frame(of: small) == firstZone }
    // The slide of 30 points is over after 30 reads, and nothing is placed after it.
    #expect(try await bench.finalFrame() == ScreenRect(x: 530, y: 390, width: 800, height: 600))
    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 530, y: 390, width: 800, height: 600))
    #expect(bench.outcomes == [.done])
  }

  @Test("a window picked up again while its drop waits for a slow command is left alone")
  func leavesAWindowThatIsHeldAgainBeforeItsTurn() async throws {
    let bench = try DragBench()
    let small = try bench.openSmallWindow()
    try await bench.start()
    let (hasBegun, begun) = AsyncStream.makeStream(of: Void.self)
    let (mayGoOn, goOn) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.afterNextSnapshot {
      begun.finish()
      for await _ in mayGoOn {}
    }
    let slow = Task {
      await bench.arranger.perform(.snap(small, [bench.zones[0]], bench.main.id))
    }
    for await _ in hasBegun {}
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    // Long enough for the window to count as still, so that its drop is in line.
    try await Task.sleep(for: .milliseconds(400))

    try await bench.press(700, 400)
    try await bench.drag(720, 420)
    goOn.finish()

    #expect(await slow.value == .done)
    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 520, y: 410, width: 800, height: 600))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a window picked up again while its drop looks up the zones is left alone")
  func leavesAWindowThatIsHeldAgainAtTheLastMoment() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    let (isHeldAgain, heldAgain) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.afterNextSnapshot {
      // In a task of its own, because this one is about to be cancelled.
      try? await Task { try await bench.press(700, 400) }.value
      heldAgain.finish()
    }

    try await bench.release(700, 400, holding: .shift)
    for await _ in isHeldAgain {}

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a cancelled drop that is still winding down does not shield the next one")
  func cancelsTheDropAfterACancelledOne() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion, lateness: 10)
    try await bench.start()
    let (isAnswered, answered) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.beforeNextTitleAreaAnswer {
      // In a task of its own, because this one is about to be cancelled.
      try? await Task { try await bench.dropQuickly() }.value
      answered.finish()
    }
    try await bench.dropQuickly()
    for await _ in isAnswered {}
    try await Task.sleep(for: .milliseconds(20))

    try await bench.press(300, 110)

    try await bench.waitForAnyDrop()
    #expect(bench.outcomes.isEmpty)
  }

  @Test(
    "a command given right after a drop has the last word",
    arguments: [SimulatedWindow.Quirk?.none, .reportsNoMotion])
  func comesBeforeALaterCommand(quirk: SimulatedWindow.Quirk?) async throws {
    let bench = try DragBench(quirk: quirk, lateness: 12)
    try await bench.start()
    try await bench.dropQuickly()

    let outcome = await bench.arranger.perform(.moveToZone(3, nil))

    #expect(outcome == .done)
    try await bench.waitForAnyDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    #expect(bench.outcomes == [.done])
  }

  @Test(
    "restoring right after a drop puts the window back where it was let go",
    arguments: [SimulatedWindow.Quirk?.none, .reportsNoMotion])
  func canBeUndoneAtOnce(quirk: SimulatedWindow.Quirk?) async throws {
    let bench = try DragBench(quirk: quirk, lateness: 12)
    try await bench.start()
    try await bench.dropQuickly()

    let outcome = await bench.arranger.perform(.position(.restoreLast))

    #expect(outcome == .done)
    try await bench.waitForAnyDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("a window dragged from zone to zone keeps the frame it had before the first")
  func keepsTheFreeFrame() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))

    try await bench.press(700, 40)
    try await bench.drag(1200, 300, holding: .shift)
    try await bench.release(1200, 300, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 1000, y: 30, width: 500, height: 900))

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("a window moved about since its last drop is free where it is dropped next")
  func takesANewFreeFrame() async throws {
    let bench = try DragBench()
    try await bench.start()
    for (x, zone) in [(700.0, 500.0), (1200, 1000)] {
      let title = try #require(await bench.frame())
      try await bench.press(title.x + 200, title.y + 10)
      try await bench.drag(x, 400, holding: .shift)
      try await bench.release(x, 400, holding: .shift)
      try await bench.waitForFrame(try ScreenRect(x: zone, y: 30, width: 500, height: 900))
    }
    try await bench.waitUntil { bench.outcomes.count == 2 }

    bench.desktop.move(bench.window, to: try ScreenRect(x: 100, y: 200, width: 640, height: 480))
    try await bench.press(300, 210)
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 640, height: 480))
  }

  @Test("a window picked up again before it was placed keeps its free frame for the next drop")
  func keepsTheFreeFrameOfACancelledDrop() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitUntil { bench.outcomes == [.done] }

    try await bench.press(700, 40)
    try await bench.drag(1200, 300, holding: .shift)
    try await bench.release(1200, 300, holding: .shift)
    try await bench.press(1200, 300)
    try await bench.drag(200, 300, holding: .shift)
    try await bench.release(200, 300, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 500, height: 900))

    // The outcome is told a moment after the window is in place.
    try await bench.waitUntil { bench.outcomes == [.done, .done] }
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("a click on the window right after a drop does not stop it", arguments: [1, 2])
  func survivesAClickOnTheWindow(clicks: Int) async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    for _ in 1...clicks {
      try await bench.press(700, 400)
      try await bench.release(700, 400)
    }

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
    try await bench.waitForAnyDrop()
    try await bench.waitForDrop()
    #expect(bench.outcomes == [.done])
  }

  @Test("a click does not bring back a drop once a later command has placed the window")
  func isNotBroughtBackAfterALaterCommand() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.dropQuickly()

    try await bench.press(700, 400)
    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)
    try await bench.release(700, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a click does not bring back a drop once the window has been restored either")
  func isNotBroughtBackAfterRestoring() async throws {
    // Late by more reads than are made, so for all anyone can tell it is still in its zone.
    let bench = try await DragBench.withSnappedWindow(quirk: .reportsNoMotion, lateness: 1000)
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(1200, 400, holding: .shift)
    try await bench.release(1200, 400, holding: .shift)

    try await bench.press(600, 40)
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    try await bench.release(600, 40)

    try await bench.waitForAnyDrop()
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a drag inside the window right after a drop is the person's, and stops it")
  func isStoppedByADragInTheWindow() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.press(700, 450)
    try await bench.drag(750, 450)
    try await bench.release(750, 450)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a click on another window right after a drop does not stop it")
  func survivesAClickElsewhere() async throws {
    let bench = try DragBench()
    _ = try bench.openSmallWindow()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.press(20, 60)
    try await bench.release(20, 60)

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("the window goes to the display under the pointer, not the one it came from")
  func dropsOnAnotherDisplay() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(-100, 400, holding: .shift)
    let targets = bench.arranger.overlays.map { [$0.display: $0.targets] }
    #expect(targets == [[bench.main.id: []], [bench.left.id: [bench.zones[2]]]])
    try await bench.release(-100, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: -400, y: 0, width: 400, height: 800))
  }

  @Test("where zones overlap the smallest under the pointer is the target")
  func prefersTheSmallestZone() async throws {
    let whole = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    let middle = Zone(bounds: try FractionalRect(x: 0.4, y: 0.4, width: 0.2, height: 0.2))
    let bench = try DragBench(layout: Layout(name: "Nested", zones: [middle, whole]))
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(100, 500, holding: .shift)
    #expect(bench.targets == [whole.id])
    try await bench.drag(750, 480, holding: .shift)

    #expect(bench.targets == [middle.id])
  }

  @Test("letting go outside every zone leaves the window where it is dropped")
  func ignoresADropOutsideEveryZone() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    // The menu bar takes the top 30 points.
    try await bench.drag(700, 20, holding: .shift)
    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
    #expect(bench.targets.isEmpty)
    try await bench.release(700, 20, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 10, width: 800, height: 600))
  }

  @Test("without access to the window's app the usual request appears and nothing moves")
  func asksForAccessToTheApp() async throws {
    let bench = try DragBench(access: .apps([]))
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitUntil { bench.arranger.accessRequest == .app(bench.editor) }
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("what came of a drop is reported")
  func reportsTheOutcome() async throws {
    let bench = try DragBench(sizing: .atLeast(width: 700, height: 400))
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForDrop()
    let taken = try ScreenRect(x: 500, y: 30, width: 700, height: 900)
    #expect(bench.outcomes == [.adjusted([Placement(window: bench.window, frame: taken)])])
  }
}
