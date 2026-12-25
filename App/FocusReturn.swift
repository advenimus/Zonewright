import AppKit

/// Gives the keyboard back to the app in front once the last window is closed. macOS leaves it with a
/// menu bar app that then has nothing to take it.
@MainActor
final class FocusReturn: AppPart {
  private let updates: AppUpdates?

  init(updates: AppUpdates?) {
    self.updates = updates
  }

  func start() {
    Task {
      for await note in NotificationCenter.default.notifications(
        named: NSWindow.willCloseNotification)
      {
        guard let closing = note.object as? NSWindow else { continue }
        // Hiding the app here would hide the window that comes next.
        if updates?.isShowing == true { continue }
        Self.leaveIfNoWindow(but: closing)
      }
    }
  }

  /// Panels without a title bar never hold the keyboard for long, so they do not count. With a Dock
  /// icon the app stays in front, as other apps do.
  static func leaveIfNoWindow(but closing: NSWindow? = nil) {
    guard NSApp.activationPolicy() == .accessory, NSApp.isActive else { return }
    let hasWindow = NSApp.windows.contains {
      $0 !== closing && $0.isVisible && $0.styleMask.contains(.titled)
    }
    if !hasWindow { NSApp.hide(nil) }
  }
}
