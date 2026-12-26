import DesktopKit
import Library
import ZoneModel

/// What came of restoring a scene so far.
struct SceneRestore {
  var match: SceneMatch
  var results: [(window: WindowID, result: PlacementResult)] = []
  /// The apps whose windows may not be moved.
  var denied: Set<AppID> = []
  var hasAppsNotOpened = false
}

extension Arranger {
  /// The windows that are open move at once. For the apps it opens it waits, and lets other commands
  /// run meanwhile. A later restore takes over the wait.
  func restoreScene(_ id: SceneID) async -> Outcome {
    guard let scene = library.scene(id) else { return .nothingToDo(.noSuchScene) }
    guard await desktop.access() != .none else { return .needsAccess([]) }
    sceneRestores += 1
    let number = sceneRestores
    let windows = scene.windows.filter { !library.ignores($0.app) }
    var restore = SceneRestore(match: SceneMatch(windows))
    let apps = Set(windows.map(\.app))
    appsOfScenes[number] = apps
    defer { appsOfScenes[number] = nil }
    let listed = await desktop.windows(of: apps)
    await moveWindows(&restore, listed, of: apps)
    if scene.opensMissingApps, number == sceneRestores {
      let missing = apps.subtracting(listed.denied).subtracting(listed.windows.compactMap(\.app))
      let opened = await open(missing, for: &restore)
      await waitForWindows(of: opened, &restore, number)
    }
    guard number == sceneRestores else { return .nothingToDo(.superseded) }
    return outcome(of: restore)
  }

  /// Returns those that were opened.
  private func open(_ apps: Set<AppID>, for restore: inout SceneRestore) async -> Set<AppID> {
    guard !apps.isEmpty else { return [] }
    let desktop = desktop
    // Together, as each can take a while to start.
    let openings = apps.map { app in
      Task {
        do { try await desktop.open(app) } catch { return AppID?.none }
        return app
      }
    }
    var opened: Set<AppID> = []
    for opening in openings {
      if let app = await opening.value { opened.insert(app) }
    }
    restore.hasAppsNotOpened = opened != apps
    return opened
  }

  /// Moves the windows of apps just opened as they come. Once every window the scene has for them is
  /// there it waits a little longer, as the first window of an app may be one that soon goes.
  private func waitForWindows(
    of apps: Set<AppID>, _ restore: inout SceneRestore, _ number: Int
  ) async {
    let began = now()
    var changed = began
    var waiting = apps
    while !waiting.isEmpty, number == sceneRestores, !Task.isCancelled,
      now() - began < Self.longestWaitForSceneWindows,
      !restore.match.isComplete(for: waiting) || now() - changed < Self.sceneWindowsSettle
    {
      let listed = await desktop.windows(of: waiting)
      let before = restore.match
      var next = before
      if !next.take(listed.windows, of: waiting).isEmpty {
        var moved = restore
        let looked = waiting
        _ = await turns.take {
          guard number == self.sceneRestores else { return .nothingToDo(.superseded) }
          await self.moveWindows(&moved, listed, of: looked)
          return .done
        }
        restore = moved
      } else {
        restore.match = next
        restore.denied.formUnion(listed.denied)
      }
      if restore.match != before { changed = now() }
      waiting.subtract(restore.denied)
      try? await Task.sleep(for: Self.pauseBetweenSceneLooks)
    }
  }

  private static var longestWaitForSceneWindows: Duration { .seconds(20) }
  private static var sceneWindowsSettle: Duration { .seconds(2) }
  private static var pauseBetweenSceneLooks: Duration { .milliseconds(200) }

  /// Moves those of the listed windows that the scene has a place for and that have not been moved
  /// yet, bringing back the ones that are hidden or minimized.
  private func moveWindows(
    _ restore: inout SceneRestore, _ listed: AppWindows, of apps: Set<AppID>
  ) async {
    let snapshot = await plannedSnapshot()
    restore.denied.formUnion(listed.denied)
    let shown = Dictionary(
      snapshot.windows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    let movable = listed.windows.filter { window in
      guard let app = window.app, !restore.denied.contains(app) else { return false }
      let isFullScreen = snapshot.displays.display(holding: window.frame)?.isFullScreen == true
      return shown[window.id] == nil || !isFullScreen
    }
    var moves: [(window: Window, frame: ScreenRect)] = []
    for (saved, window) in restore.match.take(movable, of: apps) {
      guard let frame = saved.frame(on: snapshot.displays, spacing: snapSettings.spacing) else {
        continue
      }
      if shown[window.id] == nil, let failure = await reveal(window.id) {
        restore.results.append((window.id, failure))
        continue
      }
      moves.append((shown[window.id] ?? window, frame))
    }
    let results = await place(moves)
    restore.results += zip(moves, results).map { ($0.window.id, $1) }
  }

  /// Nil when the window is now on screen.
  func reveal(_ window: WindowID) async -> PlacementResult? {
    switch await desktop.reveal(window) {
    case .shown: nil
    case .refused: .refused
    case .needsAccess(let app): .needsAccess(app)
    case .gone: .gone
    }
  }

  private func outcome(of restore: SceneRestore) -> Outcome {
    var denied = restore.denied
    let others = restore.results.filter { entry in
      guard case .needsAccess(let app?) = entry.result else { return true }
      denied.insert(app)
      return false
    }
    if !denied.isEmpty {
      return askForAccess(toAll: denied.sorted { $0.rawValue < $1.rawValue })
    }
    if restore.hasAppsNotOpened { return .refused(.appNotOpened) }
    if others.isEmpty { return .nothingToDo(.noWindows) }
    return outcome(of: others)
  }
}
