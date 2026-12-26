import Arranging
import DesktopKit
import DesktopSimulation
import Foundation
import Library
import Testing
import ZoneModel

/// An arranger with a library of its own on a desktop with two displays, each with a window.
///
/// The usable area of the main display is 1500 by 900 points at (0, 30). The other display is to its
/// right, 1500 by 900 at (1500, 0). The editor's window is on the main one, the mail app's on the
/// right one.
@MainActor
struct SceneBench {
  let editor = AppID(rawValue: "com.example.editor")
  let mail = AppID(rawValue: "com.example.mail")
  let editorWindow = WindowID(rawValue: 10)
  let mailWindow = WindowID(rawValue: 20)
  let editorPlace: ScreenRect
  let mailPlace: ScreenRect
  let main: Display
  let right: Display
  let clock = TestClock()
  let library: Library
  let desktop: SimulatedDesktop
  let arranger: Arranger

  init(access: SimulatedAccess = .allApps, folder: URL = newLibraryFolder()) throws {
    editorPlace = try ScreenRect([100, 100, 800, 600])
    mailPlace = try ScreenRect([1600, 100, 600, 450])
    main = Display(
      id: DisplayID(rawValue: "main"), bounds: try ScreenRect([0, 0, 1500, 1000]),
      usableArea: try ScreenRect([0, 30, 1500, 900]), currentSpace: nil)
    right = Display(
      id: DisplayID(rawValue: "right"), bounds: try ScreenRect([1500, 0, 1500, 900]),
      usableArea: try ScreenRect([1500, 0, 1500, 900]), currentSpace: nil)
    desktop = SimulatedDesktop(
      access: access, displays: [main, right],
      windows: [
        SimulatedWindow(id: editorWindow, app: editor, frame: editorPlace),
        SimulatedWindow(id: mailWindow, app: mail, frame: mailPlace),
      ],
      focusedWindow: editorWindow)
    library = makeLibrary([.threeColumns], in: folder)
    arranger = Arranger(desktop: desktop, library: library, now: { [clock] in clock.now })
  }

  func save(_ name: String = "Work") async throws -> SceneID {
    #expect(await arranger.perform(.saveScene(name)) == .done)
    return try #require(library.scenes.last).id
  }

  func restore(_ scene: SceneID) async -> Outcome {
    await arranger.perform(.restoreScene(scene))
  }

  /// Lets time pass until a restore is over. The arranger notes when a window came only after moving
  /// it, so a single step of the clock could fall before that, and the wait would then never end.
  func finish(_ restoring: Task<Outcome, Never>) async -> Outcome {
    let passing = Task { [clock] in
      while !Task.isCancelled {
        clock.advance(by: .milliseconds(100))
        try? await Task.sleep(for: .milliseconds(1))
      }
    }
    defer { passing.cancel() }
    return await restoring.value
  }

  func scatterEditor() throws {
    desktop.move(editorWindow, to: try ScreenRect([900, 500, 300, 200]))
  }

  /// Puts both windows somewhere else.
  func scatter() throws {
    try scatterEditor()
    desktop.move(mailWindow, to: try ScreenRect([0, 30, 400, 300]))
  }

  func frame(of window: WindowID) async -> ScreenRect? {
    await desktop.frame(of: window)
  }

  func isShown(_ window: WindowID) async -> Bool {
    await desktop.snapshot().windows.contains { $0.id == window }
  }

  func waitUntil(_ condition: () async -> Bool) async throws {
    for _ in 0..<3000 {
      if await condition() { return }
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(await condition())
  }
}
