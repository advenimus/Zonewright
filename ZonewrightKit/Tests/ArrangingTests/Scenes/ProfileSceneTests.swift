import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Scene of a display profile")
@MainActor
struct ProfileSceneTests {
  private func profile(_ bench: SceneBench, restoring scene: SceneID) throws -> ProfileID {
    let id = try bench.library.addProfile(
      named: "Desk", for: [bench.main.id, bench.right.id], copyingLayoutsInUse: false)
    try bench.library.setScene(scene, for: id)
    return id
  }

  @Test("is restored when the profile is chosen, and not when it already is in use")
  func isRestoredWhenChosen() async throws {
    let bench = try SceneBench()
    let desk = try profile(bench, restoring: try await bench.save())
    var outcomes: [Outcome] = []
    bench.arranger.onSceneRestore = { outcomes.append($0) }
    try bench.scatter()

    #expect(await bench.arranger.perform(.activateProfile(desk)) == .done)

    try await bench.waitUntil { outcomes == [.done] }
    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)

    try bench.scatter()
    #expect(await bench.arranger.perform(.activateProfile(desk)) == .done)
    #expect(await bench.arranger.perform(.activateProfile(.default)) == .done)
    #expect(outcomes == [.done])
  }

  @Test("is restored after another running copy switched away from this profile")
  func followsSavedProfile() async throws {
    let folder = newLibraryFolder()
    let bench = try SceneBench(folder: folder)
    let desk = try profile(bench, restoring: try await bench.save())
    try bench.library.activate(desk)
    try makeLibrary([.threeColumns], in: folder).activate(.default)
    try bench.scatter()

    #expect(await bench.arranger.perform(.activateProfile(desk)) == .done)

    try await bench.waitUntil { await bench.frame(of: bench.editorWindow) == bench.editorPlace }
  }

  @Test("is restored when the displays bring the profile")
  func isRestoredWhenTheDisplaysBringIt() async throws {
    let bench = try ProfileBench()
    let window = WindowID(rawValue: 10)
    let place = try ScreenRect([100, 100, 500, 400])
    bench.desktop.connect([bench.laptop, bench.monitor])
    bench.desktop.open([
      SimulatedWindow(id: window, app: AppID(rawValue: "com.example.editor"), frame: place)
    ])
    #expect(await bench.arranger.perform(.saveScene("Desk")) == .done)
    let desk = try bench.add("Desk", for: [bench.laptop, bench.monitor])
    try bench.library.setScene(try #require(bench.library.scenes.first).id, for: desk)
    bench.desktop.move(window, to: try ScreenRect([0, 0, 300, 200]))

    try await bench.start(with: [bench.laptop, bench.monitor])
    defer { bench.stop() }

    for _ in 0..<3000 where await bench.desktop.frame(of: window) != place {
      try await Task.sleep(for: .milliseconds(1))
    }
    #expect(await bench.desktop.frame(of: window) == place)
  }
}
