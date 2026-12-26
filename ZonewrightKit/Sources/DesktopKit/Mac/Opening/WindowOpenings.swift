import AppKit
import ZoneModel

/// Finds the windows that apps open, from when it is made until the task running `watch` is cancelled.
///
/// Each app tells of its new windows, so none is looked for. Only the list of running apps is read now
/// and then, as macOS does not tell of every app that starts, nor of access given to one more app.
@MainActor
final class WindowOpenings {
  private struct App {
    var start: AppStart
    /// The windows that were there before or were looked at already.
    var known: Set<WindowID>
    /// Those that have yet to show what they are, with when each was first seen.
    var undecided: [WindowID: ContinuousClock.Instant] = [:]
    var observer: WindowObserver?
    /// When it last told of a window, while that is looked for.
    var lastNews: ContinuousClock.Instant?
    var failures = 0
    var nextTry: ContinuousClock.Instant?
    /// Whether it opened windows that Zonewright could not hear of.
    var hadNoAccess = false
  }

  private static let pauseBetweenAppLooks = Duration.seconds(1)
  private static let appLookTolerance = Duration.milliseconds(500)
  /// Asking macOS whether an app may be controlled takes some work, and most answers never change.
  private static let pauseBetweenAccessChecks = Duration.seconds(5)
  /// An app that is still starting may not answer yet. Some never do.
  private static let mostFailures = 10
  /// How long a window may take to come on screen and say what it is.
  private static let longestWaitForWindow = Duration.seconds(1)
  private static let longestWaitForTabBar = Duration.milliseconds(400)
  private static let pauseBetweenWindowLooks = Duration.milliseconds(50)

  private let desktop: MacDesktop
  private let onWindow: (OpenedWindow) -> Void
  private let windowsBefore: [pid_t: [ServerWindow]]
  private let runningBefore: Set<pid_t>
  private var apps: [pid_t: App] = [:]

  init(
    on desktop: MacDesktop, besides windowsBefore: [ServerWindow],
    onWindow: @escaping (OpenedWindow) -> Void
  ) {
    self.desktop = desktop
    self.onWindow = onWindow
    self.windowsBefore = Dictionary(grouping: windowsBefore, by: \.owner)
    runningBefore = Set(NSWorkspace.shared.runningApplications.map(\.processIdentifier))
  }

  func watch() async {
    let launches = Task { [weak self] in
      let center = NSWorkspace.shared.notificationCenter
      let name = NSWorkspace.didLaunchApplicationNotification
      for await _ in center.notifications(named: name).map({ _ in () }) { self?.lookAtApps() }
    }
    let activations = Task { [weak self] in
      let center = NSWorkspace.shared.notificationCenter
      let name = NSWorkspace.didActivateApplicationNotification
      let activated = center.notifications(named: name).map { note in
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        return app?.processIdentifier
      }
      for await case let identifier? in activated { self?.checkAccessAgain(to: identifier) }
    }
    while !Task.isCancelled {
      lookAtApps()
      try? await Task.sleep(for: Self.pauseBetweenAppLooks, tolerance: Self.appLookTolerance)
    }
    launches.cancel()
    activations.cancel()
    for app in apps.values { app.observer?.stop() }
    apps = [:]
  }

  private func lookAtApps() {
    // A launch notification may already be waiting when the watch ends.
    guard !Task.isCancelled else { return }
    let running = NSWorkspace.shared.runningApplications.filter {
      $0.activationPolicy != .prohibited && $0 != .current && !$0.isTerminated
    }
    let identifiers = Set(running.map(\.processIdentifier))
    for (identifier, app) in apps where !identifiers.contains(identifier) {
      app.observer?.stop()
      apps[identifier] = nil
    }
    for app in running { follow(app) }
  }

  /// An app the person turns to may just have been given access, and is where windows open next.
  private func checkAccessAgain(to identifier: pid_t) {
    guard apps[identifier]?.hadNoAccess == true else { return }
    apps[identifier]?.nextTry = nil
    lookAtApps()
  }

  private func follow(_ running: NSRunningApplication) {
    let identifier = running.processIdentifier
    var app = apps[identifier] ?? found(running)
    defer { apps[identifier] = app }
    guard app.observer == nil, app.failures < Self.mostFailures,
      app.nextTry.map({ $0 <= .now }) != false
    else { return }
    guard MacAccess.covers(running.bundleIdentifier.map(AppID.init(rawValue:))) else {
      app.hadNoAccess = true
      app.nextTry = .now + Self.pauseBetweenAccessChecks
      return
    }
    if app.hadNoAccess {
      app.known.formUnion(ServerWindow.all(of: identifier).map(\.id))
      app.hadNoAccess = false
    }
    let observer = WindowObserver { [weak self] in
      MainActor.assumeIsolated { self?.heardOfWindow(in: identifier) }
    }
    app.observer = observer
    Task { await start(observer, for: identifier) }
  }

  private func found(_ running: NSRunningApplication) -> App {
    let identifier = running.processIdentifier
    let before = windowsBefore[identifier] ?? []
    let now = ContinuousClock.now
    let launch = running.launchDate.map { now - .seconds(-$0.timeIntervalSinceNow) }
    return App(
      start: AppStart(
        launchedAt: launch ?? (runningBefore.contains(identifier) ? nil : now),
        isLaunching: !running.isFinishedLaunching, hasWindows: before.contains(where: \.isOnScreen),
        foundAt: now),
      known: Set(before.map(\.id)))
  }

  private func start(_ observer: WindowObserver, for identifier: pid_t) async {
    let registration = await desktop.queues.run(for: identifier) {
      try? observer.register(for: identifier)
    }
    // The app or the watch may have ended during registration.
    guard apps[identifier]?.observer === observer else { return }
    if let registration {
      observer.start(registration)
      // It may have opened some before it could tell of them.
      heardOfWindow(in: identifier)
    } else {
      let failures = (apps[identifier]?.failures ?? 0) + 1
      apps[identifier]?.observer = nil
      apps[identifier]?.failures = failures
      apps[identifier]?.nextTry = .now + .seconds(failures)
    }
  }

  private func heardOfWindow(in identifier: pid_t) {
    guard apps[identifier] != nil else { return }
    let isLooking = apps[identifier]?.lastNews != nil
    apps[identifier]?.lastNews = .now
    if !isLooking { Task { await lookForWindows(in: identifier) } }
  }

  /// A window can be told of before its app lists it or has it on screen, and some apps first call it
  /// something else.
  private func lookForWindows(in identifier: pid_t) async {
    while !Task.isCancelled, let app = apps[identifier], let lastNews = app.lastNews,
      .now - lastNews < Self.longestWaitForWindow
    {
      let found = await desktop.queues.run(for: identifier) { [desktop] in
        do throws(AccessibilityFailure) {
          return try desktop.newWindows(of: identifier, besides: app.known)
        } catch {
          return []
        }
      }
      for window in found { decide(on: window, of: identifier) }
      try? await Task.sleep(for: Self.pauseBetweenWindowLooks)
    }
    guard var app = apps[identifier] else { return }
    // Whatever these are, they do not open again when they are shown later.
    app.known.formUnion(app.undecided.keys)
    app.undecided = [:]
    app.lastNews = nil
    apps[identifier] = app
  }

  private func decide(on window: FoundWindow, of identifier: pid_t) {
    switch window {
    case .opened(let window): report(window)
    case .maybeTab(let window):
      let since = firstLook(at: window.id, of: identifier)
      if .now - since >= Self.longestWaitForTabBar { report(window) }
    case .undecided(let window): _ = firstLook(at: window, of: identifier)
    case .tab(let window): apps[identifier]?.known.insert(window)
    }
  }

  private func firstLook(at window: WindowID, of identifier: pid_t) -> ContinuousClock.Instant {
    if let time = apps[identifier]?.undecided[window] { return time }
    apps[identifier]?.undecided[window] = .now
    return .now
  }

  private func report(_ window: ServerWindow) {
    guard var app = apps[window.owner] else { return }
    app.known.insert(window.id)
    let time = app.undecided.removeValue(forKey: window.id) ?? .now
    let isStarting = app.start.isStarting(openingWindowAt: time)
    apps[window.owner] = app
    onWindow(OpenedWindow(window: window.id, app: window.app, isAppStarting: isStarting))
  }
}
