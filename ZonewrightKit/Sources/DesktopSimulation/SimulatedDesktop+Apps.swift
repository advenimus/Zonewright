import DesktopKit
import ZoneModel

extension SimulatedDesktop {
  /// Makes an app one that can be opened. Opening it shows these windows, unless it has some already.
  public func install(_ app: AppID, opening windows: [SimulatedWindow] = []) {
    state.withLock { $0.installedApps[app] = windows }
  }

  /// The apps that have been opened, in order.
  public var appsOpened: [AppID] {
    state.withLock(\.appsOpened)
  }

  public func open(_ app: AppID) async throws {
    let windows: [SimulatedWindow]? = state.withLock { state in
      guard let windows = state.installedApps[app] else { return nil }
      state.appsOpened.append(app)
      return state.windows.contains { $0.app == app } ? [] : windows
    }
    guard let windows else { throw DesktopError.appNotFound(app) }
    open(windows, asAppStarts: true)
  }

  public func appsWithWindows() async -> Set<AppID> {
    state.withLock { Set($0.windows.filter { $0.kind == .ordinary }.compactMap(\.app)) }
  }

  public func windows(of apps: Set<AppID>) async -> AppWindows {
    let (listed, action) = state.withLock { state in
      defer { state.afterNextWindowList = nil }
      return (state.windows(of: apps), state.afterNextWindowList)
    }
    await action?()
    return listed
  }

  /// Runs something once, just after apps' windows have been listed and before the reader gets them.
  public func afterNextWindowList(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.afterNextWindowList = action }
  }

  public func reveal(_ window: WindowID) async -> RevealResult {
    state.withLock { state in
      guard let index = state.windows.firstIndex(where: { $0.id == window }) else { return .gone }
      let found = state.windows[index]
      if found.isOnScreen { return .shown }
      guard state.access.covers(found.app) else { return .needsAccess(found.app) }
      if found.quirk == .refuses { return .refused }
      state.windows[index].isOnScreen = true
      state.raise(window)
      return .shown
    }
  }
}

extension SimulatedDesktop.State {
  fileprivate func windows(of apps: Set<AppID>) -> AppWindows {
    var listed: [Window] = []
    var denied: Set<AppID> = []
    for window in windows where window.kind == .ordinary {
      guard let app = window.app, apps.contains(app) else { continue }
      let isCovered = access.covers(app)
      if !isCovered { denied.insert(app) }
      // Without access only what is on screen can be told, unseen windows and all.
      if isCovered ? window.quirk != .unlisted : window.isOnScreen {
        listed.append(Window(id: window.id, app: app, frame: window.frame))
      }
    }
    return AppWindows(windows: listed, denied: denied)
  }
}
