import DesktopKit
import Library
import ZoneModel

/// New windows that go to the zone of a rule, or into the first empty zone of a layout.
///
/// Each is placed once. Where its app or the person puts it afterwards, it stays.
extension Arranger {
  /// The windows an app opens cannot be heard of without access to it. So whoever makes a rule that
  /// places them asks for it here, when the app is running without.
  public func askForAccess(ifNeededBy app: AppID) async {
    if await !appsWithoutAccess(among: [app]).isEmpty { _ = askForAccess(toAll: [app]) }
  }

  /// Those of the apps that are running and may not be controlled.
  public func appsWithoutAccess(among apps: Set<AppID>) async -> Set<AppID> {
    await desktop.windows(of: apps).denied
  }

  func watchForNewWindows() {
    let isNeeded = dragging.events != nil && library.placesNewWindows
    if !isNeeded {
      newWindows.openings?.cancel()
      for app in newWindows.starting.values { app.settling?.cancel() }
      newWindows = NewWindowWatch()
    } else if newWindows.openings == nil {
      let windows = desktop.openedWindows
      newWindows.openings = Task { [weak self] in
        for await window in windows {
          guard !Task.isCancelled else { return }
          self?.windowOpened(window)
        }
      }
    }
  }

  private func windowOpened(_ opened: OpenedWindow) {
    guard !library.ignores(opened.app) else { return }
    if opened.isAppStarting || newWindows.starting[opened.app]?.settling != nil {
      waitForMoreWindows(than: opened.window, of: opened.app)
    } else {
      newWindows.waiting[opened.window] = false
      Task { await placeNewWindow(opened.window) }
    }
  }

  /// An app that opens several windows as it starts puts back those it had, so they stay where it has
  /// them. A window that has gone by then was only shown while the app was starting.
  private func waitForMoreWindows(than window: WindowID, of app: AppID?) {
    var starting = newWindows.starting[app] ?? .init()
    starting.settling?.cancel()
    starting.windows.insert(window)
    let windows = starting.windows
    for window in windows { newWindows.waiting[window] = windows.count == 1 ? true : nil }
    starting.settling = Task {
      try? await Task.sleep(for: OpenedWindow.startingAppSettles)
      let open = await desktop.openWindows(among: windows)
      guard !Task.isCancelled else { return }
      newWindows.starting[app] = .init(windows: open)
      for window in windows { newWindows.waiting[window] = nil }
      if let only = open.first, open.count == 1 {
        newWindows.waiting[only] = true
        await placeNewWindow(only)
      }
    }
    newWindows.starting[app] = starting
  }

  private func placeNewWindow(_ window: WindowID) async {
    guard let watch = newWindows.openings, let isAppStarting = newWindows.waiting[window] else {
      return
    }
    defer { if !watch.isCancelled { newWindows.waiting[window] = nil } }
    guard await !isInHand(window) else { return }
    // Its app may still be moving it to where it had it last.
    await waitUntilStill(window)
    guard !watch.isCancelled else { return }
    let unseen = await unseenWindows()
    let outcome = await turns.take {
      // The next turn may begin before this is heard of outside.
      defer { if !watch.isCancelled { self.newWindows.waiting[window] = nil } }
      let snapshot = await self.plannedSnapshot()
      guard !watch.isCancelled, let window = snapshot.windows.first(where: { $0.id == window }),
        self.isUntouched(window.id), !self.isInSceneBeingRestored(window.app),
        let frame = self.frame(
          forNew: window, in: snapshot, besides: unseen, isAppStarting: isAppStarting)
      else { return .nothingToDo(.noSuchZone) }
      return self.outcome(of: await self.place([(window, frame)])[0], for: window.id)
    }
    if outcome != .nothingToDo(.noSuchZone) { onNewWindow(outcome) }
  }

  /// A tab that is dragged out of its window becomes a window under the pointer.
  private func isInHand(_ window: WindowID) async -> Bool {
    guard let hand = await desktop.handState(), hand.isButtonDown else { return false }
    return await desktop.frame(of: window)?.contains(hand.pointer) == true
  }

  /// Whether neither a command nor the person has given the window a place yet.
  private func isUntouched(_ window: WindowID) -> Bool {
    drag?.window != window && dragging.pendingDrops[window] == nil && !isUnderWay(window)
      && !freeFrames.windows.contains(window)
  }

  private func isInSceneBeingRestored(_ app: AppID?) -> Bool {
    app.map { app in appsOfScenes.values.contains { $0.contains(app) } } == true
  }

  /// The windows on screen that their apps do not count as theirs, which no person sees. This waits
  /// for the apps, so it is asked before the turn is taken, and only when empty zones matter.
  private func unseenWindows() async -> Set<WindowID> {
    guard library.layouts.contains(where: { library.fillsEmptyZones($0.id) }) else { return [] }
    let windows = await desktop.snapshot().windows.filter { $0.app != nil }
    let listed = await desktop.windows(of: Set(windows.compactMap(\.app)))
    return Set(windows.map(\.id)).subtracting(listed.windows.map(\.id))
  }

  /// Nil when neither a rule nor the layout in use has a place for it.
  private func frame(
    forNew window: Window, in snapshot: DesktopSnapshot, besides unseen: Set<WindowID>,
    isAppStarting: Bool
  ) -> ScreenRect? {
    guard let opened = snapshot.displays.display(holding: window.frame), !opened.isFullScreen
    else { return nil }
    guard !library.ignores(window.app) else { return nil }
    if let (zone, display) = placeOfRule(for: window.app) {
      let display = snapshot.displays.first { $0.id == display } ?? snapshot.displays[0]
      return display.isFullScreen ? nil : spacedArea(of: display).frame(of: zone)
    }
    guard let layout = layout(for: opened), library.fillsEmptyZones(layout.id) else { return nil }
    let area = zonedArea(of: opened)
    if isAppStarting, area.isInZone(window.frame) { return nil }
    let others = snapshot.windows(on: opened).filter {
      $0.id != window.id && !unseen.contains($0.id) && !isAboutToMove($0)
    }
    return area.firstEmptyZone(besides: others.map { zoneFrame(of: $0, in: area) })
      .map(area.area.frame)
  }

  private func placeOfRule(for app: AppID?) -> (zone: Zone, display: DisplayID)? {
    guard case .place(let id, let display) = app.flatMap(library.rule)?.action else { return nil }
    return library.zone(id).map { ($0, display) }
  }

  /// Whether it is new and only opened where it is now. One that its app brought back into a zone
  /// stays there, unless a rule places it.
  private func isAboutToMove(_ window: Window) -> Bool {
    guard let isAppStarting = newWindows.waiting[window.id] else { return false }
    return !isAppStarting || placeOfRule(for: window.app) != nil
  }
}
