import Arranging
import DesktopKit
import DesktopSimulation
import Library
import Testing
import ZoneModel

/// An arranger on a desktop with Spaces.
///
/// The main display is 1200 by 800 points at (0, 0), with the Spaces "mail", which is showing, and
/// "code", and "film", which is a full-screen window's. The left one is as large, with "chat". Every
/// display uses three columns until told otherwise. The window is on the main display.
@MainActor
final class SpaceBench {
  let mail = SpaceID(rawValue: "mail")
  let code = SpaceID(rawValue: "code")
  let film = SpaceID(rawValue: "film")
  let chat = SpaceID(rawValue: "chat")
  let window = WindowID(rawValue: 1)
  let main: Display
  let left: Display
  let library = makeLibrary(Layout.starting)
  let desktop: SimulatedDesktop
  let arranger: Arranger
  /// What was said of each change of Space: the display and the name to show, or none.
  private(set) var announced: [String] = []
  private var following: Task<Void, Never>?

  /// `readable` is whether macOS tells of its Spaces.
  init(readable: Bool = true) throws {
    let spaces = [Space(id: mail), Space(id: code), Space(id: film, isFullScreen: true)]
    let mainArea = try ScreenRect(x: 0, y: 0, width: 1200, height: 800)
    let leftArea = try ScreenRect(x: -1200, y: 0, width: 1200, height: 800)
    main = Display(
      id: DisplayID(rawValue: "main"), bounds: mainArea, usableArea: mainArea,
      currentSpace: readable ? mail : nil, spaces: readable ? spaces : [])
    left = Display(
      id: DisplayID(rawValue: "left"), bounds: leftArea, usableArea: leftArea,
      currentSpace: readable ? chat : nil, spaces: readable ? [Space(id: chat)] : [])
    desktop = SimulatedDesktop(
      displays: [main, left],
      windows: [
        SimulatedWindow(
          id: window, app: AppID(rawValue: "com.example.editor"),
          frame: try ScreenRect(x: 100, y: 100, width: 600, height: 500))
      ],
      focusedWindow: window)
    arranger = Arranger(desktop: desktop, library: library)
    arranger.onSpaceChange = { [weak self] display, layout in
      self?.announced.append("\(display.id.rawValue): \(layout?.name ?? "-")")
    }
  }

  deinit { following?.cancel() }

  func start() async throws {
    following = Task { [arranger] in await arranger.followDesktop() }
    try await waitUntil { self.arranger.displays.count == 2 && self.desktop.inputReaders == 1 }
  }

  func stop() {
    following?.cancel()
  }

  /// Turns the main display to a Space, and waits until the arranger knows.
  func show(_ space: SpaceID) async throws {
    let changes = announced.count
    desktop.show(space, on: main.id)
    try await waitUntil { self.announced.count > changes }
  }

  func frame() async -> ScreenRect? {
    await desktop.frame(of: window)
  }

  func waitUntil(_ condition: () -> Bool) async throws {
    for _ in 0..<2000 where !condition() {
      try await Task.sleep(for: .milliseconds(1))
    }
    try #require(condition())
  }
}
