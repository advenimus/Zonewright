import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Change or end a drag before the drop")
@MainActor
struct DragEndTests {
  @Test("the zones follow the snap key, however often it is pressed and let go")
  func followsTheSnapKey() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    for _ in 1...3 {
      try await bench.drag(700, 400, holding: .shift)
      #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
      try await bench.drag(700, 400)
      #expect(bench.shownDisplays.isEmpty)
      #expect(bench.targets.isEmpty)
    }
    try await bench.release(700, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("other keys held with the snap key do not hide the zones, and alone they show none")
  func looksOnlyAtTheSnapKey() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()

    try await bench.drag(700, 400, holding: [.option, .command, .control, .function])
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(700, 400, holding: [.shift, .command])

    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
  }

  @Test("after Escape nothing shows or snaps until the next drag")
  func endsOnEscape() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    try await bench.pressEscape()
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.drag(710, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(710, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 510, y: 390, width: 800, height: 600))
    try await bench.press(710, 400)
    try await bench.drag(700, 420, holding: .shift)
    #expect(bench.targets == [bench.zones[1]])
  }

  @Test("keys are listened to for Escape only while a window is being moved")
  func listensForEscapeOnlyWhileMoving() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.press(300, 400)
    for step in 1...10 {
      try await bench.drag(300 + 20 * Double(step), 400)
      #expect(bench.desktop.escapeListeners == 0)
    }
    try await bench.release(500, 400)

    try await bench.press(300, 110)
    #expect(bench.desktop.escapeListeners == 0)
    try await bench.drag(320, 130)
    #expect(bench.desktop.escapeListeners == 1)
    try await bench.pressEscape()
    #expect(bench.desktop.escapeListeners == 0)
  }

  @Test("a release that macOS lost takes the zones away and stops listening to keys")
  func endsWithoutARelease() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)
    try await Task.sleep(for: .seconds(1))
    #expect(bench.desktop.escapeListeners == 1)

    bench.desktop.loseRelease()

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    #expect(bench.desktop.escapeListeners == 0)
    // Nobody knows where or with which keys it was let go, so it does not snap.
    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
    // macOS tells of keys as if the button were still down.
    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("the zones go away when the window closes")
  func endsWhenTheWindowCloses() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    bench.desktop.close(bench.window)
    try await bench.drag(710, 400, holding: .shift)

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("the zones go away when the app quits, even if the pointer rests")
  func endsWhenTheAppQuits() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    bench.desktop.quitApp(of: bench.window)

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
  }

  @Test("news of a window that closed does not end the drag of another that began meanwhile")
  func keepsADragThatBeganMeanwhile() async throws {
    let bench = try DragBench()
    _ = try bench.openSmallWindow()
    try await bench.start()
    try await bench.pickUpWindow()
    let (isNewsTold, newsTold) = AsyncStream.makeStream(of: Void.self)
    bench.desktop.afterNextFrameRead {
      try? await bench.press(74, 46)
      try? await bench.drag(100, 60, holding: .shift)
      newsTold.finish()
    }

    bench.desktop.quitApp(of: bench.window)
    for await _ in isNewsTold {}
    try await Task.sleep(for: .milliseconds(20))

    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
  }

  @Test("the drag ends when a display is unplugged, and the next one uses those that are left")
  func endsWhenDisplaysChange() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(-100, 400, holding: .shift)
    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])

    bench.desktop.connect([bench.main])
    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.release(-100, 400, holding: .shift)
    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: -300, y: 390, width: 800, height: 600))

    try await bench.press(-100, 400)
    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.shownDisplays == [bench.main.id])
  }

  @Test("news about the displays that changes none of them does not end the drag")
  func keepsGoingWhenDisplaysStayTheSame() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    // Told in another order, and after another Space came up.
    let main = Display(
      id: bench.main.id, bounds: bench.main.bounds, usableArea: bench.main.usableArea,
      currentSpace: SpaceID(rawValue: "other"))
    bench.desktop.connect([bench.left, main])
    try await Task.sleep(for: .milliseconds(50))
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test("the drag ends when the Dock takes more of a display, as its zones are elsewhere then")
  func endsWhenTheUsableAreaChanges() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    let main = Display(
      id: bench.main.id, bounds: bench.main.bounds,
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 850), currentSpace: nil)
    bench.desktop.connect([main, bench.left])

    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
  }

  @Test("the drag ends when access is lost, and input is watched again once it is back")
  func endsWhenAccessIsLost() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
    try await bench.waitUntil { bench.desktop.inputReaders == 0 }

    bench.desktop.setAccess(.allApps)
    try await bench.waitUntil { bench.desktop.inputReaders == 1 }
    bench.desktop.release(at: ScreenPoint(x: 700, y: 400))
    try await bench.press(700, 400)
    try await bench.drag(720, 420, holding: .shift)
    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
  }

  @Test("a press that was still being looked up when access was lost does not begin a drag")
  func forgetsAPressWhenAccessIsLost() async throws {
    let bench = try DragBench(snapshotDelay: .milliseconds(60))
    try await bench.start()

    bench.desktop.press(at: ScreenPoint(x: 300, y: 110))
    try await Task.sleep(for: .milliseconds(20))
    bench.desktop.setAccess(.none)
    try await bench.waitUntil { bench.arranger.access == Access.none }
    bench.desktop.setAccess(.allApps)
    try await bench.waitUntil { bench.desktop.inputReaders == 1 }
    try await Task.sleep(for: .milliseconds(80))
    try await bench.drag(400, 200, holding: .shift)

    #expect(bench.arranger.overlays.isEmpty)
  }

  @Test("a change from all apps to chosen apps does not interrupt a drag")
  func keepsGoingWhileThereIsAccess() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    bench.desktop.setAccess(.apps([bench.editor]))
    try await bench.waitUntil { bench.arranger.access == .chosenApps }

    #expect(bench.targets == [bench.zones[1]])
    #expect(bench.desktop.inputReaders == 1)
  }

  @Test("without any access input is not watched")
  func watchesNothingWithoutAccess() async throws {
    let bench = try DragBench(access: .none)
    let following = Task { await bench.arranger.followDesktop() }
    defer { following.cancel() }

    try await bench.waitUntil { bench.arranger.access == Access.none }
    try await Task.sleep(for: .milliseconds(20))

    #expect(bench.desktop.inputReaders == 0)
  }

  @Test("input is no longer watched, and no zones stay behind, once following ends")
  func stopsWithItsTask() async throws {
    let bench = try DragBench()
    try await bench.start()
    try await bench.pickUpWindow()
    try await bench.drag(700, 400, holding: .shift)

    bench.stop()

    try await bench.waitUntil { bench.desktop.inputReaders == 0 }
    try await bench.waitUntil { bench.arranger.overlays.isEmpty }
  }
}
