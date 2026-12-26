import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Restoring a scene that opens apps", .timeLimit(.minutes(1)))
@MainActor
struct OpenSceneAppsTests {
  /// Saves a scene of both windows and quits the mail app.
  private func sceneWithoutMail(_ bench: SceneBench, opening: Bool = true) async throws -> SceneID {
    let scene = try await bench.save()
    try bench.library.setOpensMissingApps(opening, for: scene)
    bench.desktop.quitApp(of: bench.mailWindow)
    try bench.scatterEditor()
    return scene
  }

  private func mailWindow(_ bench: SceneBench, _ number: UInt32) throws -> SimulatedWindow {
    SimulatedWindow(
      id: WindowID(rawValue: number), app: bench.mail,
      frame: try ScreenRect([40, 40, 500, 400]))
  }

  /// Runs a restore until it has opened the mail app.
  private func startRestoring(
    _ scene: SceneID, on bench: SceneBench
  ) async throws -> Task<Outcome, Never> {
    let restoring = Task { await bench.restore(scene) }
    try await bench.waitUntil { bench.desktop.appsOpened.contains(bench.mail) }
    return restoring
  }

  private func waitForMail(_ window: UInt32, on bench: SceneBench) async throws {
    try await bench.waitUntil {
      await bench.frame(of: WindowID(rawValue: window)) == bench.mailPlace
    }
  }

  @Test("is off unless the scene says so")
  func isOffByDefault() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail)
    let scene = try await sceneWithoutMail(bench, opening: false)

    #expect(await bench.restore(scene) == .done)

    #expect(bench.desktop.appsOpened.isEmpty)
    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
  }

  @Test("waits for the window of an app it opens, while other commands go on")
  func waitsWithoutBlocking() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail)
    let scene = try await sceneWithoutMail(bench)
    let restoring = try await startRestoring(scene, on: bench)

    #expect(await bench.arranger.perform(.position(.leftHalf)) == .done)
    bench.desktop.open([try mailWindow(bench, 40)])
    try await waitForMail(40, on: bench)

    #expect(await bench.finish(restoring) == .done)
  }

  @Test("waits long enough for an app's splash window to make way for the real one")
  func outlastsASplashWindow() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail, opening: [try mailWindow(bench, 40)])
    let scene = try await sceneWithoutMail(bench)
    let restoring = try await startRestoring(scene, on: bench)
    try await waitForMail(40, on: bench)

    bench.desktop.close(WindowID(rawValue: 40))
    bench.desktop.open([try mailWindow(bench, 41)])

    try await waitForMail(41, on: bench)
    #expect(await bench.finish(restoring) == .done)
  }

  @Test("gives each window that comes later the next place, and gives up after a while")
  func placesWindowsAsTheyCome() async throws {
    let bench = try SceneBench()
    let secondPlace = try ScreenRect([1700, 200, 500, 500])
    bench.desktop.open([
      SimulatedWindow(id: WindowID(rawValue: 21), app: bench.mail, frame: secondPlace)
    ])
    bench.desktop.install(bench.mail, opening: [try mailWindow(bench, 40)])
    let scene = try await sceneWithoutMail(bench)
    let restoring = try await startRestoring(scene, on: bench)
    try await waitForMail(40, on: bench)

    bench.desktop.open([try mailWindow(bench, 41)])
    try await bench.waitUntil {
      await bench.frame(of: WindowID(rawValue: 41)) == secondPlace
    }
    bench.desktop.close(WindowID(rawValue: 41))
    bench.clock.advance(by: .seconds(30))

    #expect(await restoring.value == .done)
  }

  @Test("a later restore takes over the wait of an earlier one")
  func isTakenOver() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail)
    let scene = try await sceneWithoutMail(bench)
    let other = try bench.library.addScene(
      named: "Editor", windows: [try #require(bench.library.scene(scene)).windows[0]])
    let restoring = try await startRestoring(scene, on: bench)

    #expect(await bench.restore(other) == .done)

    #expect(await restoring.value == .nothingToDo(.superseded))
  }

  @Test("opens no apps once a later restore has taken over")
  func opensNothingWhenTakenOver() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail)
    let scene = try await sceneWithoutMail(bench)
    let other = try bench.library.addScene(
      named: "Editor", windows: [try #require(bench.library.scene(scene)).windows[0]])
    bench.desktop.holdSettling()
    let restoring = Task { await bench.restore(scene) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count == 1 }
    let later = Task { await bench.restore(other) }
    try await bench.waitUntil { bench.desktop.placementsAsked.count == 2 }
    bench.desktop.letSettle()

    #expect(await restoring.value == .nothingToDo(.superseded))
    #expect(await later.value == .done)
    #expect(bench.desktop.appsOpened.isEmpty)
  }

  @Test("moves nothing once a later restore has come between a look for windows and the move")
  func movesNothingWhenTakenOver() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail, opening: [try mailWindow(bench, 40)])
    let scene = try await sceneWithoutMail(bench)
    let elsewhere = try ScreenRect([1700, 200, 500, 500])
    bench.desktop.open([
      SimulatedWindow(id: WindowID(rawValue: 21), app: bench.mail, frame: elsewhere)
    ])
    let other = try await bench.save("Elsewhere")
    bench.desktop.close(WindowID(rawValue: 21))
    let desktop = bench.desktop
    let arranger = bench.arranger
    desktop.holdSettling()
    let restoring = Task { await bench.restore(scene) }
    try await bench.waitUntil { desktop.placementsAsked.count == 1 }
    // The next look is the first one for the windows of the app that gets opened.
    desktop.afterNextWindowList {
      #expect(await arranger.perform(.restoreScene(other)) == .done)
    }
    desktop.letSettle()

    #expect(await restoring.value == .nothingToDo(.superseded))
    #expect(await bench.frame(of: WindowID(rawValue: 40)) == elsewhere)
  }

  @Test("says when an app could not be opened, and restores the rest")
  func saysWhenAnAppIsNotThere() async throws {
    let bench = try SceneBench()
    let scene = try await sceneWithoutMail(bench)

    #expect(await bench.restore(scene) == .refused(.appNotOpened))

    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
  }

  @Test("a running app whose hidden windows need access is not missing")
  func leavesADeniedAppHidden() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    try bench.library.setOpensMissingApps(true, for: scene)
    bench.desktop.install(bench.mail)
    bench.desktop.hide(bench.mailWindow)
    bench.desktop.setAccess(.apps([bench.editor]))

    #expect(await bench.restore(scene) == .needsAccess([bench.mail]))
    #expect(bench.desktop.appsOpened.isEmpty)
    #expect(await !bench.isShown(bench.mailWindow))
  }

  @Test("asks for access to an app it opened and may not move")
  func asksForAnOpenedApp() async throws {
    let bench = try SceneBench()
    bench.desktop.install(bench.mail, opening: [try mailWindow(bench, 40)])
    let scene = try await sceneWithoutMail(bench)
    bench.desktop.setAccess(.apps([bench.editor]))

    #expect(await bench.restore(scene) == .needsAccess([bench.mail]))

    #expect(bench.arranger.accessRequest == .app(bench.mail))
  }
}
