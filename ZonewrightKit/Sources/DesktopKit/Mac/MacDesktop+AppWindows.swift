import AppKit
import ZoneModel

extension MacDesktop {
  private static let longestWaitForReveal = Duration.seconds(2)
  private static let pauseBetweenRevealLooks = Duration.milliseconds(50)

  public func appsWithWindows() async -> Set<AppID> {
    Set(
      ServerWindow.owners().compactMap { owner in
        guard let app = NSRunningApplication(processIdentifier: owner),
          app.activationPolicy != .prohibited
        else { return nil }
        return AppID(processIdentifier: owner)
      })
  }

  public func windows(of apps: Set<AppID>) async -> AppWindows {
    var windows: [Window] = []
    var denied: Set<AppID> = []
    for app in apps {
      let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.rawValue)
      for process in running {
        let owner = process.processIdentifier
        let isCovered = MacAccess.covers(app)
        if !isCovered { denied.insert(app) }
        let found = isCovered ? await listed(by: owner) : nil
        windows += (found ?? ServerWindow.onScreen().filter { $0.owner == owner }).map {
          Window(id: $0.id, app: app, frame: $0.frame)
        }
      }
    }
    return AppWindows(windows: windows, denied: denied)
  }

  /// The windows an app says it has, which leaves out the unseen ones the window server also knows.
  /// Nil when the app does not answer.
  private func listed(by owner: pid_t) async -> [ServerWindow]? {
    let candidates = ServerWindow.all(of: owner)
    return await queues.run(for: owner) { [self] in
      do throws(AccessibilityFailure) {
        var found: [ServerWindow] = []
        for element in try AccessibilityElement(app: owner).windows() {
          do throws(AccessibilityFailure) {
            let id = try windowID(of: element, among: candidates)
            found += candidates.filter { $0.id == id }
          } catch .unsupported, .ambiguous, .gone {
            continue
          }
        }
        return found
      } catch {
        Log.desktop.notice(
          "An app's windows could not be listed: \(String(describing: error), privacy: .public)")
        return nil
      }
    }
  }

  public func reveal(_ id: WindowID) async -> RevealResult {
    guard let window = ServerWindow.anywhere(id) else { return .gone }
    if window.isOnScreen { return .shown }
    let app = window.app
    guard MacAccess.covers(app) else { return .needsAccess(app) }
    let failure: RevealResult? = await queues.run(for: window.owner) { [self] in
      do throws(AccessibilityFailure) {
        guard let element = try element(for: window) else { return .refused }
        let process = AccessibilityElement(app: window.owner)
        if try process.flag(kAXHiddenAttribute) {
          try process.set(kAXHiddenAttribute, to: kCFBooleanFalse)
        }
        if try element.flag(kAXMinimizedAttribute) {
          try element.set(kAXMinimizedAttribute, to: kCFBooleanFalse)
        }
        return nil
      } catch {
        Log.desktop.notice(
          "A window was not shown again: \(String(describing: error), privacy: .public)")
        return switch error {
        case .notAllowed: .needsAccess(app)
        case .gone: .gone
        case .notResponding, .unsupported, .ambiguous: .refused
        }
      }
    }
    if let failure { return failure }
    return await waitUntilShown(id) ? .shown : .refused
  }

  /// A window on its way out of the Dock changes its frame until it has arrived.
  private func waitUntilShown(_ id: WindowID) async -> Bool {
    let began = ContinuousClock.now
    var last: ScreenRect?
    while .now - began < Self.longestWaitForReveal, !Task.isCancelled {
      try? await Task.sleep(for: Self.pauseBetweenRevealLooks)
      guard let window = ServerWindow.anywhere(id) else { return false }
      if window.isOnScreen, window.frame == last { return true }
      last = window.isOnScreen ? window.frame : nil
    }
    return ServerWindow.anywhere(id)?.isOnScreen == true
  }
}
