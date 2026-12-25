import AppKit

/// A see-through panel on every Space that never takes the keyboard, so the window the person is
/// using keeps it.
final class UnfocusedPanel: NSPanel {
  init(contentRect: NSRect, level: NSWindow.Level) {
    super.init(
      contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    self.level = level
    title = "Zonewright"
    backgroundColor = .clear
    isOpaque = false
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    canHide = false
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
  }

  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}
