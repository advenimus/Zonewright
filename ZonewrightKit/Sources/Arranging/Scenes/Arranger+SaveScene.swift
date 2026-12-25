import DesktopKit
import Library
import ZoneModel

extension Arranger {
  func saveScene(named name: String) async -> Outcome {
    guard !name.asName.isEmpty else { return .refused(.noName) }
    let windows = await arrangement()
    guard !windows.isEmpty else { return .nothingToDo(.noWindows) }
    return save { () throws(LibraryError) in try library.addScene(named: name, windows: windows) }
  }

  func updateScene(_ id: SceneID) async -> Outcome {
    guard library.scene(id) != nil else { return .nothingToDo(.noSuchScene) }
    let windows = await arrangement()
    guard !windows.isEmpty else { return .nothingToDo(.noWindows) }
    return save { () throws(LibraryError) in try library.updateScene(id, windows: windows) }
  }

  /// The windows on screen as a scene keeps them, each app's in the order they were opened.
  private func arrangement() async -> [SceneWindow] {
    let snapshot = await plannedSnapshot()
    // The apps' own lists leave out the unseen windows that some of them have.
    let listed = await desktop.windows(of: Set(snapshot.windows.compactMap(\.app)))
    let real = Set(listed.windows.map(\.id))
    return snapshot.windows.filter { real.contains($0.id) && !library.ignores($0.app) }
      .sorted {
        ($0.app?.rawValue ?? "", $0.id.rawValue) < ($1.app?.rawValue ?? "", $1.id.rawValue)
      }
      .compactMap {
        SceneWindow($0, on: snapshot.displays, spacing: zoneSpacing(of: $0, in: snapshot))
      }
  }

  /// The gap and margin a window keeps in its zones, or nil when it is in none. One that was placed
  /// before they changed counts as in none, as its place is not made with them.
  private func zoneSpacing(of window: Window, in snapshot: DesktopSnapshot) -> Spacing? {
    guard let display = snapshot.displays.display(holding: window.frame) else { return nil }
    let room = freeFrames.room(of: window) ?? window.frame
    return zonedArea(of: display).zones(making: room).isEmpty ? nil : snapSettings.spacing
  }
}
