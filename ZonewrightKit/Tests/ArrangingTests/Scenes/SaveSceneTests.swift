import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Saving a scene")
@MainActor
struct SaveSceneTests {
  @Test("keeps each window's app, display, and relative and absolute place")
  func keepsThePlaces() async throws {
    let bench = try SceneBench()

    _ = try await bench.save()

    let scene = bench.library.scenes[0]
    #expect(scene.name == "Work")
    #expect(
      scene.windows == [
        SceneWindow(
          app: bench.editor, display: bench.main.id, usableArea: bench.main.usableArea,
          relative: try FractionalRect(x: 1 / 15, y: 70 / 900, width: 8 / 15, height: 2 / 3),
          absolute: bench.editorPlace),
        SceneWindow(
          app: bench.mail, display: bench.right.id, usableArea: bench.right.usableArea,
          relative: try FractionalRect(x: 1 / 15, y: 1 / 9, width: 0.4, height: 0.5),
          absolute: bench.mailPlace),
      ])
  }

  @Test("leaves out hidden windows, full-screen ones, and apps without a bundle identifier")
  func leavesSomeOut() async throws {
    let bench = try SceneBench()
    bench.desktop.hide(bench.mailWindow)
    bench.desktop.open([
      SimulatedWindow(id: WindowID(rawValue: 30), app: nil, frame: bench.editorPlace)
    ])

    _ = try await bench.save()

    #expect(bench.library.scenes[0].windows.map(\.app) == [bench.editor])

    let space = SpaceID(rawValue: "full")
    bench.desktop.connect([
      Display(
        id: bench.main.id, bounds: bench.main.bounds, usableArea: bench.main.usableArea,
        currentSpace: space, spaces: [Space(id: space, isFullScreen: true)])
    ])
    #expect(await bench.arranger.perform(.saveScene("Full")) == .nothingToDo(.noWindows))
    #expect(bench.library.scenes.count == 1)
  }

  @Test("leaves out windows that are on screen but not among their app's windows")
  func leavesOutUnlistedWindows() async throws {
    let bench = try SceneBench()
    bench.desktop.open([
      SimulatedWindow(
        id: WindowID(rawValue: 5), app: bench.editor, frame: try ScreenRect([0, 30, 200, 100]),
        quirk: .unlisted)
    ])

    _ = try await bench.save()

    #expect(
      bench.library.scenes[0].windows.map(\.absolute) == [bench.editorPlace, bench.mailPlace])
  }

  @Test("needs a name")
  func needsAName() async throws {
    let bench = try SceneBench()

    #expect(await bench.arranger.perform(.saveScene("  ")) == .refused(.noName))
    #expect(bench.library.scenes.isEmpty)
  }

  @Test("again updates the windows and keeps the name")
  func updates() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    bench.desktop.close(bench.mailWindow)

    #expect(await bench.arranger.perform(.updateScene(scene)) == .done)

    #expect(bench.library.scenes.map(\.name) == ["Work"])
    #expect(bench.library.scenes[0].windows.map(\.app) == [bench.editor])
    #expect(await bench.arranger.perform(.updateScene(SceneID())) == .nothingToDo(.noSuchScene))
  }
}
