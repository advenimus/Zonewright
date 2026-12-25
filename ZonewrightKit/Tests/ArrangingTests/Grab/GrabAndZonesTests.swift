import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// Each zone of the main display is 500 by 900, side by side from (0, 30).
@Suite("Snap a window that is dragged by any part")
@MainActor
struct GrabAndZonesTests {
  private static let chord: ModifierKeys = [.control, .option]

  @Test("with the snap key it lands in the zone under the pointer")
  func snaps() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: Self.chord.union(.shift))
    // Control is held as part of the keys that grabbed the window, so it does not span.
    try await bench.drag(1100, 400, holding: Self.chord.union(.shift))
    #expect(bench.targets == [bench.zones[2]])
    try await bench.release(1100, 400, holding: Self.chord.union(.shift))

    #expect(bench.arranger.overlays.isEmpty)
    try await bench.waitForDrop()
    #expect(bench.outcomes == [.done])
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
  }

  @Test("dropped in the zone of the window it was behind, it is the one in front")
  func snapsInFront() async throws {
    let bench = try await DragBench.withGrabs()
    _ = try bench.openWindowInMiddleZone()

    try await bench.press(200, 400, holding: Self.chord)
    try await bench.release(700, 400, holding: Self.chord.union(.shift))

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 500, height: 900))
    #expect(await bench.desktop.windowHit(at: ScreenPoint(x: 700, y: 400)) == bench.window)
  }

  @Test("it can be grabbed with the snap key already down")
  func snapsWithTheKeyDownFromTheStart() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord.union(.shift))
    try await bench.drag(700, 400, holding: Self.chord.union(.shift))

    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400)
  }

  @Test("it can be grabbed with both keys for zones already down")
  func grabsWithBothKeysDown() async throws {
    let bench = try await DragBench.withGrabs()
    // One that is not among the keys that grab.
    bench.arranger.snapSettings.spanKey = .command
    let keys = Self.chord.union([.shift, .command])

    try await bench.press(300, 400, holding: keys)
    try await bench.drag(700, 400, holding: keys)

    #expect(bench.desktop.heardByApps.isEmpty)
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400)
  }

  @Test("the span key counts once it is pressed anew")
  func spans() async throws {
    let bench = try await DragBench.withGrabs()

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)
    try await bench.drag(700, 401, holding: [.shift, .control])
    try await bench.drag(1100, 400, holding: [.shift, .control])
    #expect(bench.targets == [bench.zones[1], bench.zones[2]])
    try await bench.release(1100, 400, holding: [.shift, .control])

    try await bench.waitForFrame(try ScreenRect(x: 500, y: 30, width: 1000, height: 900))
  }

  @Test("a snap key among the keys that grab shows no zones until it is pressed anew")
  func tellsTheSnapKeyFromTheChord() async throws {
    let bench = try await DragBench.withGrabs()
    bench.arranger.snapSettings.snapKey = .option
    bench.arranger.snapSettings.spanKey = .shift

    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: Self.chord)
    #expect(bench.shownDisplays.isEmpty)
    try await bench.drag(700, 400)
    try await bench.drag(700, 400, holding: .option)
    #expect(bench.targets == [bench.zones[1]])
    try await bench.release(700, 400)
  }

  @Test("Escape hides the zones, and the window goes on with the pointer")
  func hearsEscape() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(700, 400, holding: .shift)

    try await bench.pressEscape()
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(720, 400, holding: .shift)

    try await bench.waitForFrame(try ScreenRect(x: 520, y: 100, width: 800, height: 600))
  }

  @Test("dragged out of its zone it gets its free size back under the pointer, and goes on so")
  func unsnaps() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.arranger.dragChord = .controlOption

    // A fifth of the way along the 500 points of the zone, and 370 below its top.
    try await bench.press(600, 400, holding: Self.chord)
    try await bench.drag(700, 500, holding: Self.chord)
    // A fifth of 800 is 160.
    try await bench.waitForFrame(try ScreenRect(x: 540, y: 130, width: 800, height: 600))
    for step in 1...10 {
      try await bench.drag(700 + 10 * Double(step), 500, holding: Self.chord)
    }
    try await bench.release(810, 520)

    try await bench.waitForFrame(try ScreenRect(x: 650, y: 150, width: 800, height: 600))
    #expect(bench.desktop.heardByApps.isEmpty)
  }

  @Test("while a slow app gives it its free size it is not moved, and then it catches up")
  func waitsForItsSizeBeforeItMoves() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.arranger.dragChord = .controlOption
    let desktop = bench.desktop
    desktop.beforeNextHeldPlacement {
      try? await bench.dragWithoutAMove(900, 500, holding: Self.chord)
      // The size is asked for once more, at the new place, and the pointer moves on again.
      desktop.beforeNextHeldPlacement {
        try? await bench.dragWithoutAMove(800, 450, holding: Self.chord)
      }
    }

    try await bench.press(600, 400, holding: Self.chord)
    try await bench.drag(700, 500, holding: Self.chord)

    // Held 160 along and 370 down.
    try await bench.waitForFrame(try ScreenRect(x: 640, y: 80, width: 800, height: 600))
    #expect(desktop.heldPlacements.count == 2)
    try await bench.release(800, 450, holding: Self.chord)
  }

  @Test("a quick drag out of its zone gives it its free size where it is let go")
  func unsnapsAfterAQuickDrag() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.arranger.dragChord = .controlOption

    try await bench.press(600, 400, holding: Self.chord)
    try await bench.release(700, 500, holding: Self.chord)

    try await bench.waitForFrame(try ScreenRect(x: 540, y: 130, width: 800, height: 600))
    try await bench.waitForAnyDrop()
    #expect(try await bench.frame() == ScreenRect(x: 540, y: 130, width: 800, height: 600))
  }

  @Test("with that turned off it keeps the size of its zone")
  func keepsItsSize() async throws {
    let bench = try await DragBench.withSnappedWindow()
    bench.arranger.dragChord = .controlOption
    bench.arranger.snapSettings.restoresSize = false

    try await bench.press(600, 400, holding: Self.chord)
    try await bench.drag(700, 500, holding: Self.chord)
    try await bench.release(700, 500, holding: Self.chord)

    try await bench.waitForFrame(try ScreenRect(x: 600, y: 130, width: 500, height: 900))
  }

  @Test("a command that moves it on the way has its say, and the drag goes on from there")
  func goesOnAfterACommand() async throws {
    let bench = try await DragBench.withGrabs()
    try await bench.press(300, 400, holding: Self.chord)
    try await bench.drag(350, 400, holding: Self.chord)
    bench.desktop.afterNextPlacement {
      try? await bench.drag(370, 400, holding: Self.chord)
    }

    #expect(await bench.arranger.perform(.moveToZone(3, nil)) == .done)
    #expect(try await bench.frame() == ScreenRect(x: 1000, y: 30, width: 500, height: 900))
    // 30 to the right and 50 down from where the pointer was when the command was done.
    try await bench.drag(400, 450, holding: Self.chord)

    try await bench.waitForFrame(try ScreenRect(x: 1030, y: 80, width: 500, height: 900))
    try await bench.release(400, 450)
  }
}

extension DragBench {
  /// Expects that the window is not asked to move for this.
  fileprivate func dragWithoutAMove(
    _ x: Double, _ y: Double, holding keys: ModifierKeys
  ) async throws {
    // A move asked for before may have yet to go out.
    try await Task.sleep(for: .milliseconds(50))
    let before = desktop.heldMoves
    try await drag(x, y, holding: keys)
    try await Task.sleep(for: .milliseconds(50))
    #expect(desktop.heldMoves == before)
  }
}
