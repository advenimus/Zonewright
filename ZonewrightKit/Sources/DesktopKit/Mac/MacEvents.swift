import AppKit

/// Watches macOS for changes, for as long as someone listens.
enum MacEvents {
  /// macOS sends no public notification when access changes, so it is checked this often.
  private static let accessCheckInterval = Duration.seconds(1)
  private static let accessCheckTolerance = Duration.milliseconds(500)

  static func stream() -> AsyncStream<DesktopEvent> {
    AsyncStream { continuation in
      let accessAtStart = MacAccess.level
      let watchingAccess = Task {
        await watchAccess(from: accessAtStart) { continuation.yield(.accessChanged) }
      }
      // Observers are added here, not in a task that starts later, so nothing posted in between is
      // lost. They are only ever handed back to their center, which any thread may do.
      nonisolated(unsafe) let observers = notifications.map { center, name, event in
        (
          center,
          center.addObserver(forName: name, object: nil, queue: nil) { _ in
            continuation.yield(event)
          }
        )
      }
      continuation.onTermination = { _ in
        watchingAccess.cancel()
        for (center, observer) in observers { center.removeObserver(observer) }
      }
    }
  }

  private static var notifications: [(NotificationCenter, Notification.Name, DesktopEvent)] {
    let workspace = NSWorkspace.shared.notificationCenter
    return [
      (.default, NSApplication.didChangeScreenParametersNotification, .displaysChanged),
      (workspace, NSWorkspace.activeSpaceDidChangeNotification, .spacesChanged),
      (workspace, NSWorkspace.didActivateApplicationNotification, .windowsChanged),
      (workspace, NSWorkspace.didLaunchApplicationNotification, .windowsChanged),
      (workspace, NSWorkspace.didTerminateApplicationNotification, .windowsChanged),
    ]
  }

  private static func watchAccess(from start: Access, onChange: () -> Void) async {
    var known = start
    while !Task.isCancelled {
      let current = MacAccess.level
      if current != known {
        known = current
        onChange()
      }
      try? await Task.sleep(for: accessCheckInterval, tolerance: accessCheckTolerance)
    }
  }
}
