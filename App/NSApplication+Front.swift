import AppKit

extension NSApplication {
  /// Takes the front from another app once the person chose something in a panel that had the keys.
  ///
  /// `activate` cannot: while such a panel is open this app already counts as active, so it does
  /// nothing, and after that macOS refuses, as a key pressed there is no click on this app. This one
  /// is not refused, so never use it for what the person did not ask for.
  func takeFront() {
    let front = NSWorkspace.shared.frontmostApplication
    guard let front, front != .current else { return activate() }
    if !NSRunningApplication.current.activate(from: front, options: []) {
      Log.commands.notice("macOS did not bring Zonewright to the front.")
    }
  }
}
