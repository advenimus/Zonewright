import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Dragging a window by any part when something goes wrong")
@MainActor
struct GrabFailureTests {
  private static let chord: ModifierKeys = [.control, .option]
  private static let start = ScreenPoint(x: 300, y: 400)

  @Test("an app that hangs is asked for one move at a time, and in the end for the last one")
  func waitsForASlowApp() async throws {
    let bench = try await DragBench.withGrabs()
    bench.desktop.holdUp(bench.editor)

    try await bench.press(300, 400, holding: Self.chord)
    for step in 1...20 { try await bench.drag(300 + 10 * Double(step), 400, holding: Self.chord) }
    try await bench.release(510, 400, holding: Self.chord)
    #expect(bench.desktop.heldMoves == [ScreenPoint(x: 110, y: 100)])
    // The button is free again, whatever the app does.
    try await bench.press(1200, 900)
    try await bench.release(1200, 900)
    #expect(bench.desktop.heardByApps.count == 2)
    bench.desktop.letGoOn(bench.editor)

    try await bench.waitForFrame(try ScreenRect(x: 310, y: 100, width: 800, height: 600))
    #expect(bench.desktop.heldMoves.count == 2)
  }

  @Test("a window whose app was slow to move it still ends up in the zone it was dropped in")
  func dropsAfterASlowMove() async throws {
    let bench = try await DragBench.withGrabs()
    bench.desktop.holdUp(bench.editor)
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(400, 400, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)
    // Longer than a drop waits for a window to stand still.
    try await Task.sleep(for: .milliseconds(300))
    #expect(bench.outcomes.isEmpty)
    bench.desktop.letGoOn(bench.editor)

    try await bench.waitForDrop()
    try await Task.sleep(for: .milliseconds(100))
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("a missed release ends the drag where it was, and the next press is a new one")
  func endsWithAMissedRelease() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)
    #expect(!bench.arranger.overlays.isEmpty)

    bench.desktop.missRelease()

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
    #expect(bench.desktop.heardByApps.isEmpty)
    try await bench.press(1200, 950)
    #expect(bench.desktop.heardByApps.count == 1)
  }

  @Test("a missed release after a mere press still makes it a click")
  func playsBackAClickAfterAMissedRelease() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)

    bench.desktop.missRelease()

    #expect(
      bench.desktop.heardByApps == [
        .pointerDown(at: Self.start, holding: Self.chord),
        .pointerUp(at: Self.start, holding: Self.chord),
      ])
  }

  @Test(
    "a press while a drag seems to go on means that its release was missed",
    arguments: [true, false])
  func startsOverWithANewPress(isMoved: Bool) async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    if isMoved { try await bench.drag(350, 400, holding: Self.chord) }

    try await bench.press(1200, 950)
    try await bench.release(1200, 950)

    let elsewhere = ScreenPoint(x: 1200, y: 950)
    let click: [InputEvent] = [
      .pointerDown(at: Self.start, holding: Self.chord),
      .pointerUp(at: Self.start, holding: Self.chord),
    ]
    #expect(
      bench.desktop.heardByApps == (isMoved ? [] : click) + [
        .pointerDown(at: elsewhere, holding: []), .pointerUp(at: elsewhere, holding: []),
      ])
    try await bench.waitForFrame(
      try ScreenRect(x: isMoved ? 150 : 100, y: 100, width: 800, height: 600))
  }

  @Test("until it is known what was pressed nothing is let through, and then nothing is lost")
  func waitsToKnowTheWindow() async throws {
    let bench = try await DragBench.withGrabs()
    bench.desktop.holdGrabAnswers()

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(350, 420, holding: Self.chord)
    #expect(bench.desktop.heardByApps.isEmpty)
    #expect(bench.desktop.heldMoves.isEmpty)
    bench.desktop.answerGrab()
    try await bench.release(350, 420, holding: Self.chord)
    try await bench.waitForFrame(try ScreenRect(x: 150, y: 120, width: 800, height: 600))

    // Let go before it is known, it is a press like any other, and a late answer changes nothing.
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.release(400, 400, holding: Self.chord)
    bench.desktop.answerGrab()
    #expect(bench.desktop.heardByApps.count == 2)
    try await bench.drag(500, 400)
    #expect(bench.desktop.heardByApps.count == 3)
  }

  @Test("an answer that comes after the next press does not count for that one")
  func tellsLateAnswersApart() async throws {
    let bench = try await DragBench.withGrabs()
    bench.desktop.holdGrabAnswers()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.release(300, 400, holding: Self.chord)

    // On the empty desktop.
    try await bench.press(1200, 950, holding: Self.chord)
    bench.desktop.answerGrab()
    try await bench.drag(1250, 950, holding: Self.chord)
    #expect(bench.desktop.heardByApps.count == 2)
    bench.desktop.answerGrab()
    try await bench.drag(1300, 950, holding: Self.chord)
    try await bench.release(1300, 950, holding: Self.chord)

    #expect(
      bench.desktop.heardByApps.dropFirst(2) == [
        .pointerDown(at: ScreenPoint(x: 1200, y: 950), holding: Self.chord),
        .pointerDragged(to: ScreenPoint(x: 1300, y: 950), holding: Self.chord),
        .pointerUp(at: ScreenPoint(x: 1300, y: 950), holding: Self.chord),
      ])
    #expect(bench.desktop.heldMoves.isEmpty)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("access that is lost on the way ends the drag, and presses go to their apps again")
  func endsWithLostAccess() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)

    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.desktop.inputReaders == 0 }

    #expect(bench.arranger.overlays.isEmpty)
    bench.desktop.release(at: ScreenPoint(x: 700, y: 400))
    bench.desktop.press(at: Self.start, holding: Self.chord)
    #expect(
      bench.desktop.heardByApps.last == .pointerDown(at: Self.start, holding: Self.chord))
  }

  @Test("the keys work again once access is back")
  func worksAgainWithAccess() async throws {
    let bench = try await DragBench.withGrabs()
    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.desktop.inputReaders == 0 }
    bench.desktop.setAccess(.allApps)
    try await bench.waitUntil { bench.desktop.inputReaders == 1 }
    try await bench.waitUntil { bench.desktop.isInputHandled }

    try await bench.press(300, 400, holding: Self.chord)

    #expect(bench.desktop.heardByApps.isEmpty)
    try await bench.release(300, 400)
  }

  @Test("a window Zonewright may not move ends the drag and asks for access to its app")
  func asksForAccess() async throws {
    let bench = try await DragBench.withGrabs(access: .apps([AppID(rawValue: "com.example.other")]))

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)

    try await bench.waitUntil { bench.arranger.accessRequest == .app(bench.editor) }
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(700, 400)
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a window that closes on the way ends the drag")
  func endsWithTheWindow() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)

    bench.desktop.close(bench.window)
    try await bench.drag(720, 400, holding: .shift)

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.release(720, 400)
    try await bench.press(1200, 950)
    #expect(bench.desktop.heardByApps.count == 1)
  }

  @Test("a window found to be gone when it is asked to move ends the drag")
  func endsWithAWindowThatCannotBeMoved() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)
    // Past the look that a resting pointer gets. With the clock still, no other look follows.
    try await Task.sleep(for: .milliseconds(350))
    bench.stepDuration = .zero

    bench.desktop.close(bench.window)
    try await bench.drag(720, 400, holding: .shift)

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.release(720, 400)
  }

  @Test("turned off on the way, the drag ends and the button is free")
  func endsWhenTurnedOff() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)

    bench.arranger.dragChord = nil

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.press(1200, 950)
    #expect(bench.desktop.heardByApps.count == 1)
  }
}
