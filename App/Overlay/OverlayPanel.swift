import AppKit
import Arranging
import DesktopKit
import SwiftUI

/// The zones of one display. The pointer goes through it to the window that is dragged.
@MainActor
final class OverlayPanel {
  private let picture = OverlayPicture()
  private let panel: UnfocusedPanel

  init(arranger: Arranger) {
    // Above windows, the Dock and the menu bar's level, so no app's window covers the zones.
    panel = UnfocusedPanel(contentRect: .zero, level: .statusBar)
    panel.ignoresMouseEvents = true
    panel.hasShadow = false
    panel.animationBehavior = .none
    panel.collectionBehavior.formUnion([.stationary, .ignoresCycle])
    let content = NSHostingView(rootView: ZoneOverlayView(picture: picture, arranger: arranger))
    // The panel's size comes from the display, never from what is in it.
    content.sizingOptions = []
    panel.contentView = content
  }

  func show(_ overlay: ZoneOverlay) {
    guard let frame = NSRect(overlay.area) else { return hide() }
    if panel.frame != frame { panel.setFrame(frame, display: false) }
    picture.update(from: overlay)
    if !overlay.isShown {
      panel.orderOut(nil)
    } else if !panel.isVisible {
      panel.orderFrontRegardless()
    }
  }

  func hide() {
    picture.clearTarget()
    panel.orderOut(nil)
  }

  func close() {
    panel.close()
  }
}
