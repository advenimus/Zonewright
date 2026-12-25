import AppKit

extension NSWindow {
  /// Shows a window of a menu bar app over the other apps' windows, and gives it the keyboard.
  func bringToFront() {
    NSApp.activate()
    makeKeyAndOrderFront(nil)
    // A menu bar app is not always allowed to become active, and this must still be seen.
    orderFrontRegardless()
  }
}
