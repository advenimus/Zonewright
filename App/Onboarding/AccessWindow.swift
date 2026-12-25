import AppKit
import SwiftUI

/// The window that explains access.
@MainActor
final class AccessWindow {
  private var window: NSWindow?

  func show(_ message: AccessMessage) {
    let window = window ?? makeWindow()
    self.window = window
    let content = NSHostingController(
      rootView: AccessView(message: message) { [weak self] in self?.close() })
    window.title = message.title
    window.contentViewController = content
    // Centering needs the final size, which SwiftUI otherwise sets later.
    window.setContentSize(content.view.fittingSize)
    if !window.isVisible { window.center() }
    window.bringToFront()
  }

  func close() {
    window?.close()
    window = nil
  }

  private func makeWindow() -> NSWindow {
    let window = NSWindow(
      contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered,
      defer: false)
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    return window
  }
}
