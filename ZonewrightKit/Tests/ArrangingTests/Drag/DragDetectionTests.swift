import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Tell a dragged window from other drags")
@MainActor
struct DragDetectionTests {
  @Test("without the snap key a dragged window shows no zones and stays where it is dropped")
  func needsTheSnapKey() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.pickUpWindow()
    try await bench.drag(700, 400)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.release(700, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 500, y: 390, width: 800, height: 600))
  }

  @Test("a drag that selects text shows nothing and moves nothing, however long it goes on")
  func ignoresTextSelection() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 400, holding: .shift)
    for step in 1...40 {
      try await bench.drag(300 + 10 * Double(step), 400, holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a text selection that begins just below the title bar shows nothing")
  func ignoresTextSelectionNearTheTop() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 135, holding: .shift)
    for step in 1...40 {
      try await bench.drag(300 + 10 * Double(step), 135, holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
  }

  @Test("a quick text selection moves nothing")
  func ignoresAQuickTextSelection() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 400, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("a drag that begins where there is no window shows nothing")
  func ignoresTheEmptyDesktop() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(1200, 800, holding: .shift)
    for step in 1...40 {
      try await bench.drag(1200, 800 - 15 * Double(step), holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
  }

  @Test("dragging a floating panel does not snap the window under it")
  func ignoresAFloatingPanel() async throws {
    let bench = try DragBench()
    let panel = try bench.openPanel(.panel)
    try await bench.start()

    try await bench.press(500, 110, holding: .shift)
    for step in 1...10 {
      try await bench.drag(500 + 20 * Double(step), 110 + 30 * Double(step), holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
    try await bench.release(700, 410, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == bench.startFrame)
    #expect(try await bench.frame(of: panel) == ScreenRect(x: 600, y: 400, width: 300, height: 200))
  }

  @Test("a panel that lets the pointer through, such as an overlay, does not get in the way")
  func seesThroughAnOverlay() async throws {
    let bench = try DragBench()
    _ = try bench.openPanel(.clickThroughPanel)
    try await bench.start()

    try await bench.press(500, 110, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)

    #expect(bench.targets == [bench.zones[1]])
  }

  @Test(
    "a drag that resizes a window shows nothing, whichever edge or corner it takes",
    arguments: [
      (101.0, 400.0), (899.0, 400.0), (500.0, 101.0), (500.0, 699.0), (101.0, 101.0),
      (899.0, 699.0),
    ])
  func ignoresResizing(x: Double, y: Double) async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(x, y, holding: .shift)
    for step in 1...40 {
      try await bench.drag(x + 5 * Double(step), y + 4 * Double(step), holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
    let resized = await bench.frame()
    #expect(resized != bench.startFrame)
    try await bench.release(x + 200, y + 160, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == resized)
  }

  @Test("a resize shows and snaps nothing even if the app calls the window's rim its title area")
  func ignoresResizingFromAWrongTitleArea() async throws {
    let bench = try DragBench(quirk: .callsItsRimTitleArea)
    try await bench.start()

    try await bench.press(894, 106, holding: .shift)
    for step in 1...10 {
      try await bench.drag(894 + 5 * Double(step), 106 - 3.75 * Double(step), holding: .shift)
      #expect(bench.arranger.overlays.isEmpty)
    }
    #expect(bench.desktop.titleAreaQuestions == 0)
    try await bench.release(944, 68.5, holding: .shift)

    try await bench.waitForAnyDrop()
    // The corner went 50 points to the right and 37.5 up.
    #expect(try await bench.frame() == ScreenRect(x: 100, y: 62.5, width: 850, height: 637.5))
  }

  @Test("a quick resize snaps nothing even if the app calls the window's rim its title area")
  func ignoresAQuickResizeFromAWrongTitleArea() async throws {
    let bench = try DragBench(quirk: .callsItsRimTitleArea)
    try await bench.start()

    try await bench.press(894, 106, holding: .shift)
    try await bench.drag(944, 68.5, holding: .shift)
    try await bench.release(944, 68.5, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 100, y: 62.5, width: 850, height: 637.5))
  }

  @Test("a window that takes another size as it is picked up counts as moved")
  func allowsForASizeChange() async throws {
    let bench = try DragBench(quirk: .takesSizeWhenDragged(width: 600, height: 400))
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(320, 130, holding: .shift)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(340, 150, holding: .shift)

    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
  }

  @Test("a window that only shifts by a point or two was clicked, not dragged")
  func ignoresAShiftOfAPoint() async throws {
    let bench = try DragBench()
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(302, 110, holding: .shift)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(303, 110, holding: .shift)

    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
  }

  @Test("a window moved and let go faster than it is looked at still snaps")
  func countsAVeryQuickDrag() async throws {
    let bench = try DragBench()
    try await bench.start()
    bench.stepDuration = .milliseconds(4)

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.desktop.frameReads == 0)
    try await bench.release(700, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
    #expect(bench.desktop.titleAreaQuestions == 0)
  }

  @Test("a fast mouse does not make it ask where the window is with every move")
  func limitsLooks() async throws {
    let bench = try DragBench()
    try await bench.start()
    bench.stepDuration = .milliseconds(4)

    // 100 moves at 4 milliseconds each, with one look allowed every 30: 400 / 30 is 13.
    try await bench.press(300, 110)
    for step in 1...100 { try await bench.drag(300 + Double(step), 110) }

    #expect(bench.desktop.frameReads <= 13)
    #expect(bench.desktop.frameReads >= 10)
    #expect(bench.arranger.overlays.count == 2)
  }
}
