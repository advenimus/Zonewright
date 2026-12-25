import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

/// The window fills the middle zone, 500 by 900 at (500, 30), when it is pressed. The third zone is
/// as big, at (1000, 30).
@Suite("Move a window by a command while the button is held in it")
@MainActor
struct CommandDuringDragTests {
  @Test(
    "a text selection that goes on while the window is on its way does not undo the command",
    arguments: [ModifierKeys(), .shift])
  func leavesTheCommandAlone(keys: ModifierKeys) async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 400, holding: keys)
    bench.desktop.afterNextPlacement {
      try? await bench.drag(620, 400, holding: keys)
      try? await bench.drag(640, 400, holding: keys)
    }

    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)
    try await bench.drag(660, 400, holding: keys)
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(660, 400, holding: keys)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    #expect(bench.desktop.heldPlacements.isEmpty)
  }

  @Test(
    "a text selection that ends while the window is on its way does not undo the command",
    arguments: [ModifierKeys(), .shift])
  func leavesTheCommandAloneAfterwards(keys: ModifierKeys) async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 400, holding: keys)
    bench.desktop.afterNextPlacement {
      try? await bench.drag(640, 400, holding: keys)
      try? await bench.release(640, 400, holding: keys)
      // An app may take this long to settle, and the end of the selection is looked into meanwhile.
      try? await Task.sleep(for: .milliseconds(300))
    }

    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    #expect(bench.outcomes.isEmpty)
  }

  @Test(
    "a text selection does not undo two quick commands, the second given before the first is done")
  func leavesQuickCommandsAlone() async throws {
    let bench = try await DragBench.withSnappedWindow(quirk: .movesLate)
    try await bench.press(600, 400, holding: .shift)
    bench.desktop.holdSettling()
    let asked = bench.desktop.placementsAsked.count
    let first = Task { await bench.arranger.perform(.step(.left)) }
    let second = Task { await bench.arranger.perform(.step(.right)) }
    let third = Task { await bench.arranger.perform(.step(.right)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count == asked + 3 }
    try await bench.drag(620, 400, holding: .shift)
    bench.desktop.letSettle()
    #expect(await first.value == .nothingToDo(.superseded))
    #expect(await second.value == .nothingToDo(.superseded))
    #expect(await third.value == .done)

    try await bench.drag(660, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(660, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("nor does a click that follows such a text selection")
  func leavesTheCommandAloneAfterAClick() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 400, holding: .shift)
    bench.desktop.afterNextPlacement {
      try? await bench.drag(640, 400, holding: .shift)
      try? await bench.release(640, 400, holding: .shift)
      try? await bench.press(1100, 400)
    }

    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)
    try await bench.release(1100, 400)

    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a window that is really dragged on after the command still snaps where it is dropped")
  func countsADragThatGoesOn() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    bench.desktop.afterNextPlacement { try? await bench.drag(610, 50, holding: .shift) }
    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)

    try await bench.drag(300, 400, holding: .shift)
    #expect(bench.targets == [bench.zones[0]])
    try await bench.release(300, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 0, y: 30, width: 500, height: 900))
  }

  @Test("a dragged window gets its free size back only once a command that moves it is done")
  func unsnapsAfterTheCommand() async throws {
    let bench = try await DragBench.withSnappedWindow()
    try await bench.press(600, 40, holding: .shift)
    try await bench.drag(650, 60, holding: .shift)
    bench.desktop.holdSettling()
    let asked = bench.desktop.placementsAsked.count
    let command = Task { await bench.arranger.perform(.moveToZone(3, nil)) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count > asked }

    try await bench.drag(700, 80)
    try await Task.sleep(for: .milliseconds(100))
    #expect(bench.desktop.heldPlacements.isEmpty)
    bench.desktop.letSettle()

    #expect(await command.value == .done)
    try await bench.waitUntil { !bench.desktop.heldPlacements.isEmpty }
    try await bench.release(700, 80)
  }

  @Test("a drag counts from its start when the window refuses the command")
  func countsADragDuringARefusedCommand() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.desktop.stopResponding(bench.editor)
    try await bench.press(600, 40, holding: .shift)
    bench.desktop.afterNextPlacement { try? await bench.drag(700, 200, holding: .shift) }
    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .refused(.windowRefused))

    try await bench.drag(701, 200, holding: .shift)

    #expect(bench.targets == [bench.zones[1]])
  }

  @Test("a command for another window leaves the drag as it is")
  func leavesTheDragAloneWhenAnotherWindowIsPlaced() async throws {
    let bench = try DragBench()
    try await bench.start()
    let small = try bench.openSmallWindow()
    try await bench.press(300, 110, holding: .shift)

    #expect(await bench.arranger.perform(.snap(small, [bench.zones[0]], bench.main.id)) == .done)
    #expect(try await bench.frame(of: small) == ScreenRect(x: 0, y: 30, width: 500, height: 900))

    try await bench.drag(700, 400, holding: .shift)
    #expect(bench.shownDisplays == [bench.main.id, bench.left.id])
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400, holding: .shift)
    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
  }

  @Test(
    "a text selection does not undo Restore Last Size either", arguments: [ModifierKeys(), .shift])
  func leavesARestoredWindowAlone(keys: ModifierKeys) async throws {
    let bench = try DragBench()
    try await bench.start()
    // As big as the zone, so that all there is to see of the command is a move.
    let free = try ScreenRect(x: 200, y: 30, width: 500, height: 900)
    bench.desktop.move(bench.window, to: free)
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    try await bench.press(600, 400, holding: keys)
    bench.desktop.afterNextPlacement { try? await bench.drag(620, 400, holding: keys) }

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)
    for step in 2...5 { try await bench.drag(600 + 20 * Double(step), 400, holding: keys) }
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(700, 400, holding: keys)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == free)
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a text selection begun while a dropped window takes its free size does not move it")
  func leavesAnUnsnappedWindowAlone() async throws {
    let bench = try await DragBench.withSnappedWindow()
    let free = try ScreenRect(x: 540, y: 190, width: 800, height: 600)
    let (selection, hasSelected) = AsyncStream.makeStream(of: Void.self)
    let onTheWay = try ScreenRect(x: 600, y: 190, width: 800, height: 600)
    bench.desktop.afterNextPlacement {
      try? await bench.press(700, 400, holding: .shift)
      // An app takes its size and its place one after the other.
      bench.desktop.move(bench.window, to: onTheWay)
      try? await bench.drag(720, 400, holding: .shift)
      bench.desktop.move(bench.window, to: free)
      try? await bench.drag(740, 400, holding: .shift)
      hasSelected.finish()
    }
    bench.stepDuration = .milliseconds(4)
    try await bench.press(600, 40)
    try await bench.drag(700, 200)
    bench.stepDuration = .milliseconds(50)
    try await bench.release(700, 200)
    for await _ in selection {}
    // Takes its turn after the window has been placed.
    _ = await bench.arranger.perform(.showPalette)

    try await bench.drag(760, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(760, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == free)
    #expect(bench.outcomes.isEmpty)
  }

  /// The app is asked about its title area during a slow drag, and only after a quick one.
  @Test(
    "a text selection does not count when a command puts the title bar where it began",
    arguments: [Duration.milliseconds(50), .milliseconds(4)])
  func leavesTheCommandAloneWhenTheTitleBarComesUnderThePress(step: Duration) async throws {
    let bench = try DragBench()
    bench.stepDuration = step
    try await bench.start()
    let free = try ScreenRect(x: 400, y: 390, width: 800, height: 500)
    bench.desktop.move(bench.window, to: free)
    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)
    try await bench.press(600, 400, holding: .shift)
    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)

    for step in 1...10 { try await bench.drag(600 + 20 * Double(step), 400, holding: .shift) }
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(800, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(bench.desktop.titleAreaQuestions == 1)
    #expect(await bench.frame() == free)
    #expect(bench.outcomes.isEmpty)
  }

  @Test("a drag from the title area still counts after a command, when its app reports no motion")
  func countsADragFromTheTitleAreaAfterACommand() async throws {
    let bench = try await DragBench.withSnappedWindow(quirk: .reportsNoMotion)
    try await bench.press(600, 40, holding: .shift)
    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)

    for step in 1...10 { try await bench.drag(600 - 30 * Double(step), 200, holding: .shift) }

    try await bench.waitUntil { bench.targets == [bench.zones[0]] }
  }
}
