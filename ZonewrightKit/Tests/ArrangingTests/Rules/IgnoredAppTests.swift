import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// The dragged window is 800 by 600 at (100, 100), on a display whose usable area is 1500 by 900
/// points at (0, 30), in three columns.
@Suite("Windows of an app that a rule ignores")
@MainActor
struct IgnoredAppTests {
  private func ignoreEditor(on bench: DragBench) throws {
    try bench.arranger.library.save(AppRule(app: bench.editor, action: .ignore))
  }

  @Test("show no zones when dragged with the snap key, and stay where they are let go")
  func ignoresSnapDrags() async throws {
    let bench = try DragBench()
    try ignoreEditor(on: bench)
    try await bench.start()

    try await bench.press(300, 110, holding: .shift)
    try await bench.drag(700, 400, holding: .shift)
    try await bench.drag(720, 400, holding: .shift)
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(720, 400, holding: .shift)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == (try ScreenRect([520, 390, 800, 600])))
    #expect(bench.outcomes.isEmpty)
  }

  @Test("do not snap at an edge of the display")
  func ignoresEdges() async throws {
    let bench = try DragBench()
    try ignoreEditor(on: bench)
    try await bench.start()

    try await bench.pickUpWindow()
    try await bench.drag(1499, 400)
    bench.clock.advance(by: .seconds(1))
    try await bench.drag(1499, 401)
    #expect(bench.arranger.overlays.isEmpty)
    try await bench.release(1499, 401)

    try await bench.waitForAnyDrop()
    #expect(await bench.frame() == (try ScreenRect([1299, 391, 800, 600])))
  }

  @Test("cannot be dragged by any part, also when the rule comes while that is on")
  func ignoresGrabs() async throws {
    let chord: ModifierKeys = [.control, .option]
    let bench = try await DragBench.withGrabs()
    try ignoreEditor(on: bench)

    try await bench.press(300, 400, holding: chord)
    try await bench.drag(400, 500, holding: chord)
    try await bench.release(400, 500, holding: chord)

    #expect(bench.desktop.heldMoves.isEmpty)
    #expect(
      bench.desktop.heardByApps.first
        == .pointerDown(
          at: ScreenPoint(x: 300, y: 400), holding: chord))
    #expect(await bench.frame() == bench.startFrame)

    try bench.arranger.library.deleteRule(for: bench.editor)
    try await bench.press(300, 400, holding: chord)
    try await bench.drag(350, 420, holding: chord)
    try await bench.waitForFrame(try ScreenRect([150, 120, 800, 600]))
    try await bench.release(350, 420, holding: chord)
  }

  @Test("offer nothing on their green button")
  func ignoresTheGreenButton() async throws {
    let bench = try await DragBench.withPicker(menuDelay: .milliseconds(700))
    try ignoreEditor(on: bench)

    bench.rest(on: bench.button)

    try await bench.waitForAnyPicker()
    #expect(bench.arranger.greenPicker == nil)
    try await bench.waitUntil { bench.desktop.isGreenButtonMenuShown }
  }

  @Test("still follow a keyboard command")
  func followsCommands() async throws {
    let bench = try DragBench()
    try ignoreEditor(on: bench)

    #expect(await bench.arranger.perform(.moveToZone(2, nil)) == .done)

    #expect(await bench.frame() == (try ScreenRect([500, 30, 500, 900])))
  }

  @Test("stay out of a filled layout, also when one of them has focus")
  func staysOutOfAFill() async throws {
    let bench = try DragBench()
    try ignoreEditor(on: bench)
    let small = try bench.openSmallWindow()

    #expect(await bench.arranger.perform(.fillLayout) == .done)

    #expect(await bench.frame(of: small) == (try ScreenRect([0, 30, 500, 900])))
    #expect(await bench.frame() == bench.startFrame)
  }

  @Test("are not asked for when they may not be controlled")
  func asksNothingForAFill() async throws {
    let bench = try DragBench(access: .apps([]))
    try ignoreEditor(on: bench)

    #expect(await bench.arranger.perform(.fillLayout) == .nothingToDo(.noWindows))
  }

  @Test("are left out of a scene that is saved")
  func staysOutOfASavedScene() async throws {
    let bench = try SceneBench()
    try bench.library.save(AppRule(app: bench.editor, action: .ignore))

    _ = try await bench.save()

    #expect(bench.library.scenes[0].windows.map(\.app) == [bench.mail])
  }

  @Test("are left alone, and their app is not opened, by a scene from before the rule")
  func staysOutOfARestoredScene() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    try bench.library.setOpensMissingApps(true, for: scene)
    try bench.library.save(AppRule(app: bench.editor, action: .ignore))
    try bench.scatter()

    #expect(await bench.restore(scene) == .done)
    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([900, 500, 300, 200])))
    #expect(await bench.frame(of: bench.mailWindow) == bench.mailPlace)

    bench.desktop.quitApp(of: bench.editorWindow)
    #expect(await bench.restore(scene) == .done)
    #expect(bench.desktop.appsOpened.isEmpty)
  }
}
