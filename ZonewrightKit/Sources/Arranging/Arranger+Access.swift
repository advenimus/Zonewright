import DesktopKit
import ZoneModel

extension Arranger {
  func accessDidChange(to access: Access) {
    self.access = access
    if access == .none {
      stopFollowingDrags()
      // Allowing one app is no longer what the person has to do.
      dismissAccessRequest()
      closePalette()
    } else {
      startFollowingDrags()
      letGrabWindows()
    }
  }

  /// The person does not want to be asked now.
  public func dismissAccessRequest() {
    accessWait?.cancel()
    accessRequest = nil
  }

  func askForAccess(to app: AppID?, of window: WindowID) -> Outcome {
    let apps = app.map { [$0] } ?? []
    if requestLimit.allowsRequest(for: app, at: now()) {
      showAccessRequest(for: app, of: window)
    }
    return .needsAccess(apps)
  }

  /// Asks for several apps in one notice.
  func askForAccess(toAll apps: [AppID]) -> Outcome {
    var isAllowed = false
    // Each counts as asked, so that no later command asks for it again right away.
    for app in apps where requestLimit.allowsRequest(for: app, at: now()) { isAllowed = true }
    if isAllowed { showAccessRequest(forAll: apps) }
    return .needsAccess(apps)
  }

  /// Ends once none of the apps is running without access.
  private func showAccessRequest(forAll apps: [AppID]) {
    accessWait?.cancel()
    accessRequest = apps.count == 1 ? .app(apps[0]) : .apps(apps)
    accessWait = Task { [weak self, desktop] in
      while !Task.isCancelled, await !desktop.windows(of: Set(apps)).denied.isEmpty {
        try? await Task.sleep(for: Self.pauseBetweenAccessLooks)
      }
      if !Task.isCancelled { self?.accessRequest = nil }
    }
  }

  private static var pauseBetweenAccessLooks: Duration { .milliseconds(500) }

  /// Takes the place of an earlier request, and ends once the app is allowed or has quit.
  private func showAccessRequest(for app: AppID?, of window: WindowID) {
    accessWait?.cancel()
    accessRequest = app.map(AccessRequest.app) ?? .allApps
    accessWait = Task { [weak self, desktop] in
      _ = await desktop.waitForAccess(toAppOf: window)
      // Cancelled means the request was dismissed or made way for a later one.
      if !Task.isCancelled { self?.accessRequest = nil }
    }
  }
}
