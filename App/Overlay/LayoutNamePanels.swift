import AppKit
import Arranging
import DesktopKit
import SwiftUI
import ZoneModel

/// Shows the name of a layout for a moment on the display where a Space brought it.
@MainActor
final class LayoutNamePanels: AppPart {
  private static let timeShown = Duration.milliseconds(1200)
  private static let fadeTime = Duration.milliseconds(250)

  private let arranger: Arranger
  private var panels: [DisplayID: UnfocusedPanel] = [:]
  private var endings: [DisplayID: Task<Void, Never>] = [:]

  init(arranger: Arranger) {
    self.arranger = arranger
  }

  func start() {
    arranger.onSpaceChange = { [weak self] display, layout in
      self?.close(display.id)
      if let layout { self?.show(layout, on: display) }
    }
  }

  private func show(_ layout: ZoneModel.Layout, on display: Display) {
    guard let area = NSRect(display.usableArea) else { return }
    let content = NSHostingView(rootView: LayoutNameCard(layout: layout))
    let size = content.fittingSize
    let panel = UnfocusedPanel(
      contentRect: NSRect(
        x: area.midX - size.width / 2, y: area.midY - size.height / 2,
        width: size.width, height: size.height),
      level: .statusBar)
    panel.ignoresMouseEvents = true
    panel.collectionBehavior.formUnion([.stationary, .ignoresCycle])
    panel.contentView = content
    panel.orderFrontRegardless()
    panels[display.id] = panel
    AccessibilityNotification.Announcement("Layout \(layout.name)").post()
    endings[display.id] = Task { [weak self] in
      do {
        try await Task.sleep(for: Self.timeShown)
        Self.fade(panel)
        // Not left to the end of the animation, which never comes while the display is asleep.
        try await Task.sleep(for: Self.fadeTime)
      } catch { return }
      self?.close(display.id)
    }
  }

  private static func fade(_ panel: NSPanel) {
    NSAnimationContext.runAnimationGroup { context in
      context.duration = fadeTime / .seconds(1)
      panel.animator().alphaValue = 0
    }
  }

  private func close(_ display: DisplayID) {
    endings.removeValue(forKey: display)?.cancel()
    panels.removeValue(forKey: display)?.close()
  }
}
