import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

@Suite("Restoring a scene")
@MainActor
struct RestoreSceneTests {
  @Test("returns each window to its place")
  func returnsEachWindow() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    try bench.scatter()

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
    #expect(await bench.frame(of: bench.mailWindow) == bench.mailPlace)
  }

  @Test("maps a window of a missing display to the same relative place")
  func mapsAMissingDisplay() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    bench.desktop.connect([bench.main])
    try bench.scatter()

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
    #expect(await bench.frame(of: bench.mailWindow) == (try ScreenRect([100, 130, 600, 450])))
  }

  @Test("keeps the relative place on a display whose size changed")
  func followsAResizedDisplay() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    let small = try ScreenRect([0, 0, 750, 450])
    bench.desktop.connect([
      Display(id: bench.right.id, bounds: small, usableArea: small, currentSpace: nil)
    ])

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.mailWindow) == (try ScreenRect([50, 50, 300, 225])))
  }

  @Test("keeps the relative place of a maximized window on a display that got smaller")
  func shrinksAMaximizedWindow() async throws {
    let bench = try SceneBench()
    bench.desktop.move(bench.mailWindow, to: bench.right.bounds)
    let scene = try await bench.save()
    let small = try ScreenRect([1500, 0, 750, 450])
    bench.desktop.connect([
      bench.main,
      Display(id: bench.right.id, bounds: small, usableArea: small, currentSpace: nil),
    ])

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.mailWindow) == small)
  }

  @Test("moves a window along with a display that moved")
  func followsAMovedDisplay() async throws {
    let bench = try SceneBench()
    bench.desktop.move(bench.mailWindow, to: try ScreenRect([1500, 0, 750, 900]))
    let scene = try await bench.save()
    let moved = try ScreenRect([1728, 0, 1500, 900])
    bench.desktop.connect([
      bench.main,
      Display(id: bench.right.id, bounds: moved, usableArea: moved, currentSpace: nil),
    ])

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.mailWindow) == (try ScreenRect([1728, 0, 750, 900])))
  }

  @Test("returns a window that stuck out of its display exactly where it was")
  func keepsAWindowThatSticksOut() async throws {
    let bench = try SceneBench()
    let hanging = try ScreenRect([2700, 500, 600, 600])
    bench.desktop.move(bench.mailWindow, to: hanging)
    let scene = try await bench.save()
    try bench.scatter()

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.mailWindow) == hanging)
  }

  @Test("matches the windows of an app in the order they were opened, not the order in front")
  func matchesByOrder() async throws {
    let bench = try SceneBench()
    let second = WindowID(rawValue: 11)
    let secondPlace = try ScreenRect([950, 100, 500, 600])
    bench.desktop.open([SimulatedWindow(id: second, app: bench.editor, frame: secondPlace)])
    let scene = try await bench.save()
    try bench.scatter()
    bench.desktop.raise(bench.editorWindow)

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
    #expect(await bench.frame(of: second) == secondPlace)
  }

  @Test("brings back windows that are hidden or minimized")
  func bringsWindowsBack() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    try bench.scatter()
    bench.desktop.hide(bench.editorWindow)
    bench.desktop.hide(bench.mailWindow)

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.isShown(bench.editorWindow))
    #expect(await bench.isShown(bench.mailWindow))
    #expect(await bench.frame(of: bench.mailWindow) == bench.mailPlace)
  }

  @Test("leaves a window in full screen where it is")
  func leavesFullScreenWindows() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    try bench.scatter()
    let space = SpaceID(rawValue: "full")
    bench.desktop.connect([
      bench.main,
      Display(
        id: bench.right.id, bounds: bench.right.bounds, usableArea: bench.right.usableArea,
        currentSpace: space, spaces: [Space(id: space, isFullScreen: true)]),
    ])
    bench.desktop.move(bench.mailWindow, to: bench.right.bounds)

    #expect(await bench.restore(scene) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
    #expect(await bench.frame(of: bench.mailWindow) == bench.right.bounds)
  }

  @Test("remembers the places the windows had before")
  func remembersTheEarlierPlaces() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()
    try bench.scatter()
    _ = await bench.restore(scene)

    #expect(await bench.arranger.perform(.position(.restoreLast)) == .done)

    #expect(await bench.frame(of: bench.editorWindow) == (try ScreenRect([900, 500, 300, 200])))
  }

  @Test("says when the scene is gone, when no window of it is open, and when access is off")
  func saysWhyNothingHappens() async throws {
    let bench = try SceneBench()
    let scene = try await bench.save()

    #expect(await bench.restore(SceneID()) == .nothingToDo(.noSuchScene))

    bench.desktop.setAccess(.none)
    #expect(await bench.restore(scene) == .needsAccess([]))

    bench.desktop.setAccess(.allApps)
    bench.desktop.close(bench.editorWindow)
    bench.desktop.close(bench.mailWindow)
    #expect(await bench.restore(scene) == .nothingToDo(.noWindows))
  }

  @Test("names every app it may not move in one notice, and moves the others")
  func asksOnce() async throws {
    let bench = try SceneBench()
    let third = AppID(rawValue: "com.example.notes")
    bench.desktop.open([
      SimulatedWindow(id: WindowID(rawValue: 30), app: third, frame: bench.editorPlace)
    ])
    let scene = try await bench.save()
    try bench.scatter()
    bench.desktop.setAccess(.apps([bench.editor]))

    #expect(await bench.restore(scene) == .needsAccess([bench.mail, third]))

    #expect(bench.arranger.accessRequest == .apps([bench.mail, third]))
    #expect(await bench.frame(of: bench.editorWindow) == bench.editorPlace)
    #expect(await bench.frame(of: bench.mailWindow) == (try ScreenRect([0, 30, 400, 300])))

    bench.desktop.setAccess(.apps([bench.editor, bench.mail, third]))
    try await bench.waitUntil { bench.arranger.accessRequest == nil }
  }
}
