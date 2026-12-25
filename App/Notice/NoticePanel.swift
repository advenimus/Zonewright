import AppKit
import SwiftUI

/// Shows the notice in the top right corner, above other windows, without taking focus from them.
@MainActor
final class NoticePanel {
  private static let margin = 12.0

  private var panel: NSPanel?

  /// Takes the place of what it was showing. The panel never takes the keyboard, so VoiceOver is
  /// told what it says.
  func show(_ view: some View, announcing announcement: String) {
    close()
    let content = FirstClickHostingView(rootView: view)
    let panel = UnfocusedPanel(
      contentRect: NSRect(origin: .zero, size: content.fittingSize), level: .floating)
    panel.contentView = content
    panel.hasShadow = true
    if let area = NSScreen.main?.visibleFrame {
      panel.setFrameTopLeftPoint(
        NSPoint(
          x: area.maxX - panel.frame.width - Self.margin, y: area.maxY - Self.margin))
    }
    panel.orderFrontRegardless()
    self.panel = panel
    NSAccessibility.post(
      element: NSApplication.shared, notification: .announcementRequested,
      userInfo: [
        .announcement: announcement,
        .priority: NSAccessibilityPriorityLevel.high.rawValue,
      ])
  }

  func close() {
    panel?.close()
    panel = nil
  }
}

/// Acts on the first click, because a panel's app is not the active one.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
