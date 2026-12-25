import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Unsnap a window by dragging it away")
@MainActor
struct UnsnapTests {
  @Test("it gets its free size back during the drag, with the pointer on the same part of it")
  func restoresTheFreeSize() async throws {
    let bench = try await DragBench.withSnappedWindow()

    // A fifth of the way along the 500 points of the title bar, 10 below the top.
    try await bench.press(600, 40)
    try await bench.drag(700, 200)

    // A fifth of 800 is 160.
    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("when its app is slow, it is brought back under the pointer and stays there")
  func catchesUpWithThePointer() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.beforeNextHeldPlacement { try? await bench.drag(900, 400) }

    try await bench.press(600, 40)
    try await bench.drag(700, 200)

    // Held 160 along and 10 down, as before.
    try await bench.waitForFrame(try ScreenRect(x: 740, y: 390, width: 800, height: 600))
    try await bench.drag(800, 300)
    try await bench.release(800, 300)
    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 640, y: 290, width: 800, height: 600))
  }

  @Test("let go while a slow app gives it its size, it ends up where it was let go")
  func endsWhereItIsLetGoMeanwhile() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.beforeNextHeldPlacement { try? await bench.release(900, 400) }

    try await bench.press(600, 40)
    try await bench.drag(700, 200)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 740, y: 390, width: 800, height: 600))
  }

  @Test("let go while it is being brought back under the pointer, it ends up where it was let go")
  func endsWhereItIsLetGoDuringTheCorrection() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.beforeNextHeldPlacement {
      try? await bench.drag(900, 400)
      bench.desktop.beforeNextHeldPlacement { try? await bench.release(800, 300) }
    }

    try await bench.press(600, 40)
    try await bench.drag(700, 200)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 640, y: 290, width: 800, height: 600))
  }

  @Test("a hand that never rests does not make it move again and again")
  func isCorrectedOnce() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.beforeNextHeldPlacement {
      try? await bench.drag(900, 400)
      bench.desktop.beforeNextHeldPlacement { try? await bench.drag(800, 300) }
    }

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.waitUntil { bench.desktop.heldPlacements.count == 2 }
    for step in 1...10 { try await bench.drag(800 + 10 * Double(step), 300) }

    #expect(bench.desktop.heldPlacements.count == 2)
  }

  @Test("it is resized once, then follows the pointer and stays where it is let go")
  func resizesOnce() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40)

    try await bench.drag(610, 48)
    // The size is given from where the pointer is then, so the pointer must not have moved on.
    try await bench.waitUntil { !bench.desktop.heldPlacements.isEmpty }
    for step in 2...20 { try await bench.drag(600 + 10 * Double(step), 40 + 8 * Double(step)) }
    try await bench.release(800, 200)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 640, y: 190, width: 800, height: 600))
    #expect(bench.desktop.heldPlacements.count == 1)
    #expect(bench.outcomes.isEmpty)
  }

  @Test(
    "resizing a snapped window keeps the size the person gives it",
    arguments: [(501.0, 400.0), (999.0, 400.0), (750.0, 929.0), (501.0, 929.0)])
  func ignoresResizing(x: Double, y: Double) async throws {
    let bench = try await DragBench.withSnappedWindow()

    try await bench.press(x, y)
    for step in 1...10 { try await bench.drag(x + 5 * Double(step), y - 4 * Double(step)) }
    let resized = await bench.frame()
    try await bench.release(x + 50, y - 40)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == resized)
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test("a window resized by hand since it was snapped is left at that size")
  func leavesAHandResizedWindow() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.move(bench.window, to: try ScreenRect(x: 500, y: 30, width: 400, height: 900))

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 600, y: 190, width: 400, height: 900))
  }

  @Test("dropped straight into another zone it is not resized on the way, and keeps its free size")
  func keepsTheFreeSizeForAnotherZone() async throws {
    let bench = try await DragBench.withSnappedWindow()

    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(900, 200, holding: .shift)
    try await bench.drag(1200, 400, holding: .shift)
    try await bench.release(1200, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 1000, y: 30, width: 500, height: 900))

    #expect(bench.desktop.heldPlacements.isEmpty)
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("let go with the snap key held where there is no zone, it gets its free size back")
  func restoresWhenLetGoWhereThereIsNoZone() async throws {
    let bench = try await DragBench.withSnappedWindow()

    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)
    // The menu bar, 10 below which the pointer holds the window.
    try await bench.release(700, 10, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 0, width: 800, height: 600))
  }

  @Test("its size comes back only after the commands before it have run")
  func waitsForItsTurn() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let finishCommand = try await bench.holdUpCommands()

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await Task.sleep(for: .milliseconds(50))
    #expect(bench.desktop.heldPlacements.isEmpty)
    await finishCommand()

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("with the snap key down again before its turn came, it keeps its size until it is let go")
  func keepsItsSizeWhileTheSnapKeyIsHeldAgain() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let finishCommand = try await bench.holdUpCommands()

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.drag(700, 200, holding: .shift)
    await finishCommand()
    // Takes its turn after what the drag put in line, so that has run by the time this returns.
    _ = await bench.arranger.perform(.showPalette)
    #expect(bench.desktop.heldPlacements.isEmpty)

    try await bench.drag(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("let go before its turn came, it gets its size back where it was let go, not before")
  func isNotMovedBackAfterTheRelease() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let finishCommand = try await bench.holdUpCommands()

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.drag(900, 400)
    try await bench.release(900, 400)
    await finishCommand()

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 740, y: 390, width: 800, height: 600))
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test("picked up again before its size came back where it was dropped, it is left alone")
  func leavesAWindowThatIsHeldAgainBeforeItsTurn() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let finishCommand = try await bench.holdUpCommands()
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)
    // Long enough for the window to count as still, so that its size is in line to come back.
    try await Task.sleep(for: .milliseconds(400))

    try await bench.press(700, 200, holding: .shift)
    try await bench.drag(800, 300, holding: .shift)
    await finishCommand()

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 700, y: 290, width: 500, height: 900))
  }

  @Test("picked up again while it is looked at a last time, it is left alone")
  func leavesAWindowThatIsHeldAgainAtTheLastMoment() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let finishCommand = try await bench.holdUpCommands()
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)
    // Long enough for the window to count as still, so that only the last look is to come.
    try await Task.sleep(for: .milliseconds(400))
    let (isHeldAgain, heldAgain) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.afterNextFrameRead {
      // In a task of its own, because this one is about to be cancelled.
      try? await Task { try await bench.press(700, 200) }.value
      heldAgain.finish()
    }

    await finishCommand()
    for await _ in isHeldAgain {}

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 600, y: 190, width: 500, height: 900))
  }

  @Test("let go for another window while it is being corrected, it does not get that one's frame")
  func isNotGivenTheFrameOfTheNextWindow() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let small = try bench.openSmallWindow()
    let snapped = await bench.arranger.perform(.snap(small, [bench.zones[0]], bench.main.id))
    #expect(snapped == .done)
    let (isNextDragged, nextDragged) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.beforeNextHeldPlacement {
      try? await bench.drag(900, 400)
      bench.desktop.afterNextFrameRead {
        try? await bench.release(900, 400)
        try? await bench.press(100, 40)
        try? await bench.drag(200, 200)
        nextDragged.finish()
      }
    }

    try await bench.press(600, 40)
    try await bench.drag(700, 200)

    // Reading a frame before that would take the place of the read that is meant.
    for await _ in isNextDragged {}

    // A fifth of the way along the 500 points it had in its zone, which is 18 of 90.
    let free = try ScreenRect(x: 182, y: 190, width: 90, height: 60)
    try await bench.waitUntil { await bench.frame(of: small) == free }
    let given = bench.desktop.heldPlacements.filter { $0.window == bench.window }.map(\.frame)
    #expect(try given == [ScreenRect(x: 540, y: 190, width: 800, height: 600)])
  }

  @Test("a window that refuses its size is asked for it once in a drag")
  func asksARefusingWindowOnce() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.stopResponding(bench.editor)
    bench.desktop.beforeNextHeldPlacement { try? await bench.drag(610, 60) }

    try await bench.press(600, 40)
    try await bench.drag(620, 56)
    try await bench.waitUntil { !bench.desktop.heldPlacements.isEmpty }
    for step in 2...10 { try await bench.drag(600 + 20 * Double(step), 40 + 16 * Double(step)) }

    #expect(bench.desktop.heldPlacements.count == 1)
  }

  @Test("a window that takes another size as it is dragged keeps that one")
  func leavesASizeTakenInTheDrag() async throws {
    let bench = try await DragBench.withSnappedWindow(
      quirk: .takesSizeWhenDragged(width: 600, height: 400))

    try await bench.press(600, 40)
    for step in 1...5 { try await bench.drag(600 + 20 * Double(step), 40 + 16 * Double(step)) }
    try await bench.release(700, 120)

    try await bench.waitForAnyDrop()
    // The window went 100 to the right and 80 down.
    #expect(try await bench.frame() == ScreenRect(x: 600, y: 110, width: 600, height: 400))
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test("a window whose free size is that of its zone is not asked to take it")
  func asksNothingWhenTheSizeIsTheSame() async throws {
    let bench = try DragBench()
    try await bench.start()
    bench.desktop.move(bench.window, to: try ScreenRect(x: 100, y: 100, width: 500, height: 900))
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.waitForAnyDrop()
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test("once unsnapped a window is free, even when it is put back where it was snapped")
  func forgetsTheSnappedFrame() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)
    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))

    bench.desktop.move(bench.window, to: try ScreenRect(x: 500, y: 30, width: 500, height: 900))

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .nothingToDo(.noFreeFrame))
  }

  @Test("after Escape the window can still be dragged out of its zone to its free size")
  func restoresAfterEscape() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)
    try await bench.pressEscape()

    try await bench.drag(720, 220)
    try await bench.release(720, 220)

    try await bench.waitForFrame(try ScreenRect(x: 560, y: 210, width: 800, height: 600))
  }

  @Test("after Escape the snap key snaps nothing, and the free size still comes back")
  func restoresAfterEscapeWithTheSnapKeyHeld() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)
    try await bench.pressEscape()

    try await bench.release(900, 300, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 740, y: 290, width: 800, height: 600))
  }

  @Test("a change of displays during the drag does not cost the window its free size")
  func restoresAfterADisplayChange() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)

    bench.desktop.connect([bench.main])
    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.release(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("a click right after a flick does not cost the window its free size")
  func restoresAfterAClickOnAFlickedWindow() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.stepDuration = .milliseconds(4)
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.press(700, 200)
    try await bench.release(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("a click before the app has moved the window does not cost it its free size either")
  func restoresAfterAClickOnAWindowYetToMove() async throws {
    let bench = try await DragBench.withSnappedWindow(quirk: .reportsNoMotion, lateness: 20)
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.press(600, 40)
    try await bench.release(600, 40)

    let free = try ScreenRect(x: 540, y: 190, width: 800, height: 600)
    // Reading the frame is what lets the late move go on.
    try await bench.waitUntil { await bench.frame() == free }
    #expect(await bench.finalFrame() == free)
  }

  @Test("a window keeps its snapped size when unsnapping is turned off")
  func canBeTurnedOff() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.arranger.snapSettings.restoresSize = false

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 600, y: 190, width: 500, height: 900))
  }

  @Test("a window dragged and let go faster than it is looked at gets its free size back")
  func restoresAfterAVeryQuickDrag() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.stepDuration = .milliseconds(4)

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test(
    "a window whose app reports no motion gets its free size back once it has moved",
    arguments: [3, 12])
  func restoresAWindowThatMovesLate(lateness: Int) async throws {
    let bench = try await DragBench.withSnappedWindow(quirk: .reportsNoMotion, lateness: lateness)

    try await bench.press(600, 40)
    for _ in 1...8 { try await bench.drag(700, 200) }
    #expect(bench.desktop.heldPlacements.isEmpty)
    try await bench.release(700, 200)

    let free = try ScreenRect(x: 540, y: 190, width: 800, height: 600)
    // Reading the frame is what lets the late move go on.
    try await bench.waitUntil { await bench.frame() == free }
    #expect(await bench.finalFrame() == free)
  }

  @Test("a window spanned by dragging is restored the same way, and can be snapped again")
  func restoresASpannedWindow() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(200, 400, holding: [.shift, .control])
    try await bench.drag(700, 400, holding: [.shift, .control])
    try await bench.release(700, 400, holding: [.shift, .control])
    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 1000, height: 900))
    try await bench.waitUntil { bench.outcomes == [.done] }

    // A quarter of the way along the 1000 points, which is 200 of 800.
    try await bench.press(250, 40)
    try await bench.drag(600, 200)
    try await bench.waitForFrame(try ScreenRect(x: 400, y: 190, width: 800, height: 600))
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    // Where it was when it was first dragged into a zone.
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("letting go of the snap key on the way restores the size there and then")
  func restoresWhenTheSnapKeyIsLetGo() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)
    #expect(bench.desktop.heldPlacements.isEmpty)

    try await bench.drag(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("letting go of the snap key just before the button restores the size too")
  func restoresWhenTheSnapKeyIsLetGoWithTheButton() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)

    try await bench.release(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("a quick drag that rests with the button down restores the size without waiting for a move")
  func restoresWhileThePointerRests() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.stepDuration = .milliseconds(4)

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    #expect(bench.desktop.frameReads == 0)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("a window picked up again before its size came back gets it in the next drag")
  func keepsTheFreeSizeWhenPickedUpAgain() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.stepDuration = .milliseconds(4)
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)

    try await bench.press(700, 200)
    bench.stepDuration = .milliseconds(50)
    try await bench.drag(800, 300)

    // The second drag holds the window where the first one did.
    try await bench.waitForFrame(try ScreenRect(x: 640, y: 290, width: 800, height: 600))
  }

  @Test(
    "a drag in a snapped window that does not move it changes nothing",
    arguments: [SimulatedWindow.Quirk?.none, .reportsNoMotion])
  func ignoresADragThatMovesNothing(quirk: SimulatedWindow.Quirk?) async throws {
    let bench = try await DragBench.withSnappedWindow(quirk: quirk)

    try await bench.press(600, 400)
    for step in 1...10 { try await bench.drag(600 + 10 * Double(step), 400) }
    try await bench.release(700, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test("a title drag that never moves the window leaves it its size and its way back")
  func keepsTheRecordOfAWindowThatNeverMoves() async throws {
    // Late by more reads than a drop makes, so it stays put as far as anyone can tell.
    let bench = try await DragBench.withSnappedWindow(quirk: .reportsNoMotion, lateness: 1000)

    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    try await bench.release(700, 200)
    try await bench.waitForAnyDrop()

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
  }

  @Test("a click that shifts the window by a point does not cost it its free size")
  func restoresAfterAJitteryClick() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40)
    try await bench.drag(601, 40)
    try await bench.release(601, 40)
    #expect(try await bench.frame() == ScreenRect(x: 501, y: 30, width: 500, height: 900))

    // A fifth of the way along the title bar, which now begins at 501.
    try await bench.press(601, 40)
    try await bench.drag(701, 200)

    // A fifth of 800 is 160.
    try await bench.waitForFrame(try ScreenRect(x: 541, y: 190, width: 800, height: 600))
  }

  @Test("shaky clicks do not add up to a move")
  func restoresAfterManyShakyClicks() async throws {
    let bench = try await DragBench.withSnappedWindow()
    for step in 0..<4 {
      let x = 600 + 2 * Double(step)
      try await bench.press(x, 40)
      try await bench.drag(x + 2, 40)
      try await bench.release(x + 2, 40)
    }
    #expect(try await bench.frame() == ScreenRect(x: 508, y: 30, width: 500, height: 900))

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a window grabbed as soon as it is in its zone still gets its free size back")
  func restoresAWindowGrabbedAtOnce() async throws {
    let bench = try DragBench()
    try await bench.start()
    bench.desktop.afterNextPlacement { try? await bench.press(600, 40) }
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)

    try await bench.drag(700, 200)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 190, width: 800, height: 600))
  }

  @Test("a window grabbed as soon as it is in its zone goes on to another with its free frame")
  func keepsTheFreeFrameOfAWindowGrabbedAtOnce() async throws {
    let bench = try DragBench(sizing: .atLeast(width: 600, height: 400))
    try await bench.start()
    bench.desktop.afterNextPlacement {
      try? await bench.press(700, 40, holding: .shift)
      try? await bench.drag(1200, 300, holding: .shift)
    }
    _ = await bench.arranger.perform(.moveToZone(2, nil))
    try await bench.release(1200, 300, holding: .shift)
    try await bench.waitForDrop()

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a command that moves a window out of its zone while it is dragged keeps its free frame")
  func keepsTheFreeFrameForACommandDuringTheDrag() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(700, 200, holding: .shift)

    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test(
    "a click while a command moves the window to another zone does not undo that",
    arguments: [ModifierKeys(), .shift], [600.0, 601])
  func leavesACommandAloneAfterAClick(keys: ModifierKeys, releaseX: Double) async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.afterNextSnapshot { try? await bench.press(600, 40, holding: keys) }
    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)

    try await bench.drag(releaseX, 40, holding: keys)
    try await bench.release(releaseX, 40, holding: keys)

    try await bench.waitForAnyDrop()
    let shift = releaseX - 600
    #expect(
      try await bench.frame() == ScreenRect(x: 1000 + shift, y: 30, width: 500, height: 900))
    #expect(bench.outcomes.isEmpty)
    #expect(bench.desktop.heldPlacements.isEmpty)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a shaky click while a command is still moving the window does not undo that either")
  func leavesACommandUnderWayAloneAfterAClick() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.afterNextSnapshot { try? await bench.press(600, 40) }
    bench.desktop.afterNextPlacement { try? await bench.drag(601, 40) }

    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)
    // Takes its turn after what the click may have put in line.
    _ = await bench.arranger.perform(.showPalette)
    try await bench.release(601, 40)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1001, y: 30, width: 500, height: 900))
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test(
    "a drag inside a window that a command has just moved changes nothing",
    arguments: [ModifierKeys(), .shift])
  func leavesACommandAloneAfterATextSelection(keys: ModifierKeys) async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.afterNextSnapshot { try? await bench.press(600, 400, holding: keys) }
    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)

    for step in 1...5 { try await bench.drag(600 + 20 * Double(step), 400, holding: keys) }
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(700, 400, holding: keys)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
  }

  @Test("without access to the app any more, dragging the window away asks for it")
  func asksForAccess() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.setAccess(.apps([]))

    try await bench.press(600, 40)
    try await bench.drag(700, 200)

    try await bench.waitUntil { bench.arranger.accessRequest == .app(bench.editor) }
    #expect(try await bench.frame() == ScreenRect(x: 600, y: 190, width: 500, height: 900))
  }

}

extension DragBench {
  /// The window is 800 by 600 at (100, 100) when free, and now fills the middle zone, which is 500
  /// by 900 at (500, 30).
  static func withSnappedWindow(
    quirk: SimulatedWindow.Quirk? = nil, lateness: Int = 3
  ) async throws -> DragBench {
    let bench = try DragBench(quirk: quirk, lateness: lateness)
    try await bench.start()
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    return bench
  }
}
