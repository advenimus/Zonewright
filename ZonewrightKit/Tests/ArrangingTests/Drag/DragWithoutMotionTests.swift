import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Drag a window whose app reports no motion")
@MainActor
struct DragWithoutMotionTests {
  @Test("a drag that began in the title area shows the zones and snaps the window")
  func countsADragFromTheTitleArea() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    for step in 1...10 {
      try await bench.drag(300 + 40 * Double(step), 110 + 30 * Double(step), holding: .shift)
    }
    #expect(await bench.frame() == bench.startFrame)
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id, bench.left.id] }
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 410, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("a quick drag shows the zones once the pointer has rested over them for a moment")
  func countsAQuickDragThatRests() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
    bench.clock.advance(by: .seconds(3))

    try await bench.waitUntil { bench.targets == [bench.zones[1]] }
    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
  }

  @Test("a quick drag that is let go at once still snaps the window")
  func countsAQuickDragThatEnds() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.dropQuickly()

    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test(
    "an app that moves its window only a while after the drop does not undo the snap",
    arguments: [12, 40])
  func waitsForTheMoveToShow(lateness: Int) async throws {
    let bench = try DragBench(quirk: .reportsNoMotion, lateness: lateness)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    for _ in 1...6 { try await bench.drag(700, 400, holding: .shift) }
    try await bench.waitUntil { bench.targets == [bench.zones[1]] }
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("a window whose app never moves it is placed all the same")
  func placesAWindowThatNeverMoves() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion, lateness: 1000)
    try await bench.start()

    try await bench.dropQuickly()

    try await bench.waitForDrop()
    #expect(bench.outcomes == [.done])
  }

  @Test("the zones go away when it turns out that the window is being resized")
  func endsWhenTheSizeChangesAfterAll() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()
    try await bench.press(300, 110, holding: .shift)
    for _ in 1...6 { try await bench.drag(700, 400, holding: .shift) }
    try await bench.waitUntil { bench.shownDisplays == [bench.main.id, bench.left.id] }

    bench.desktop.move(bench.window, to: try ScreenRect(x: 100, y: 100, width: 850, height: 600))
    try await bench.drag(710, 400, holding: .shift)

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a drag let go while the app is still asked about its title area snaps the window")
  func countsADragThatEndsBeforeTheAnswer() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()
    bench.desktop.beforeNextTitleAreaAnswer {
      try? await bench.release(700, 400, holding: .shift)
    }

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    bench.clock.advance(by: .seconds(3))

    try await bench.waitForDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("an answer that comes after the drag has ended does not count for the next drag")
  func ignoresALateAnswer() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()
    let (isAnswered, answered) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.beforeNextTitleAreaAnswer {
      // In a task of its own, because this one is about to be cancelled.
      try? await Task {
        try await bench.release(700, 400)
        try await bench.press(300, 400)
        try await bench.drag(330, 400, holding: .shift)
      }.value
      answered.finish()
    }

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    bench.clock.advance(by: .seconds(3))
    for await _ in isAnswered {}
    try await Task.sleep(for: .milliseconds(20))

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a window that its app moves before it answers was dragged")
  func countsAMoveBeforeTheAnswer() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion, lateness: 2)
    try await bench.start()
    // The first look finds the window where it was, and this one completes its move.
    bench.desktop.beforeNextTitleAreaAnswer { _ = await bench.frame() }

    try await bench.dropQuickly()

    try await bench.waitForDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("a quick drag that is too short snaps nothing")
  func needsDistanceAtTheEnd() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(323, 110, holding: .shift)
    try await bench.release(323, 110, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(try await bench.finalFrame() == ScreenRect(x: 123, y: 100, width: 800, height: 600))
  }

  @Test("the snap key may be pressed at the end of a long drag")
  func countsALateSnapKey() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110)
    for step in 1...10 { try await bench.drag(300 + 40 * Double(step), 110) }
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.drag(700, 110, holding: .shift)

    try await bench.waitUntil { bench.shownDisplays == [bench.main.id, bench.left.id] }
  }

  @Test("a short drag does not count, however long it takes")
  func needsDistance() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    for _ in 1...20 { try await bench.drag(323, 110, holding: .shift) }
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.drag(324, 110, holding: .shift)

    try await bench.waitUntil { bench.shownDisplays == [bench.main.id, bench.left.id] }
  }

  @Test("a quick drag does not count until apps that do report motion would have done so")
  func needsTime() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    // Each step takes 50 milliseconds, so the sixth is a quarter of a second after the first.
    try await bench.press(300, 110, holding: .shift)
    for _ in 1...5 {
      try await bench.drag(500, 110, holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
    try await bench.drag(500, 110, holding: .shift)

    try await bench.waitUntil { bench.shownDisplays == [bench.main.id, bench.left.id] }
  }

  @Test("holding the button still for long does not make the next short move count")
  func countsTimeFromTheFirstMove() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    bench.clock.advance(by: .seconds(5))
    try await bench.drag(500, 110, holding: .shift)

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a key pressed before the pointer moves does not start the time either")
  func countsOnlyMovesOfThePointer() async throws {
    let bench = try DragBench(quirk: .reportsNoMotion)
    try await bench.start()

    try await bench.press(300, 110)
    try await bench.drag(300, 110, holding: .shift)
    bench.clock.advance(by: .seconds(5))
    try await bench.drag(500, 110, holding: .shift)

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("the app is asked about its title area once in a drag, and only with the snap key held")
  func asksOnce() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 400)
    for step in 1...20 { try await bench.drag(300 + 10 * Double(step), 400) }
    #expect(bench.desktop.titleAreaQuestions == 0)
    for step in 21...40 { try await bench.drag(300 + 10 * Double(step), 400, holding: .shift) }
    #expect(bench.desktop.titleAreaQuestions == 1)
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(bench.desktop.titleAreaQuestions == 1)
  }

  @Test("resizing from the top edge does not count when the window has reached its limit")
  func ignoresAResizeThatHasStopped() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(500, 101, holding: .shift)
    for _ in 1...20 {
      try await bench.drag(500, 800, holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
  }
}
