import AppKit

extension MacDesktop {
  private static let longestWaitForHandingBack = Duration.milliseconds(500)

  public func handBackFront() async {
    guard let app = await Self.yieldToAppBehind() else { return }
    let began = ContinuousClock.now
    while .now - began < Self.longestWaitForHandingBack, !Task.isCancelled {
      let front = await MainActor.run { NSWorkspace.shared.frontmostApplication }
      if front?.processIdentifier == app { return }
      try? await Task.sleep(for: .milliseconds(20))
    }
    Log.desktop.notice("The app that was in front did not come back to it.")
  }

  /// Nil when Zonewright is not in front. Bringing it forward brought only its own windows up, so the
  /// front window of another app is still that of the app the person was in.
  @MainActor
  private static func yieldToAppBehind() -> pid_t? {
    let zonewright = ProcessInfo.processInfo.processIdentifier
    let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
    guard NSApplication.shared.isActive || front == zonewright,
      let owner = ServerWindow.onScreen().first?.owner,
      let app = NSRunningApplication(processIdentifier: owner)
    else { return nil }
    NSApplication.shared.yieldActivation(to: app)
    app.activate(from: .current, options: [])
    return owner
  }
}
