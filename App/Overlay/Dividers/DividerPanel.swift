import AppKit
import Arranging
import DesktopKit
import Observation
import SwiftUI

/// The handle of the divider under the pointer. It is as small as the handle, so that everything
/// beside the line still takes the mouse.
@MainActor
final class DividerPanel: AppPart {
  private let arranger: Arranger
  private let picture = DividerPicture()
  private let panel: UnfocusedPanel

  init(arranger: Arranger) {
    self.arranger = arranger
    // Among ordinary windows, so that menus, the Dock and floating panels stay above it.
    panel = UnfocusedPanel(contentRect: .zero, level: .normal)
    // Left out here is what would let it show beside a full-screen window.
    panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
    panel.hasShadow = false
    panel.animationBehavior = .none
    // Set outright, macOS no longer lets the mouse through where the panel is see-through.
    panel.ignoresMouseEvents = false
    panel.contentView = DividerGrip(picture: picture, arranger: arranger)
  }

  func start() {
    Task {
      for await handle in Observations({ [arranger] in arranger.dividerHandle }) { show(handle) }
    }
  }

  /// Nil when there is no divider under the pointer.
  private func show(_ handle: DividerHandle?) {
    guard let handle, let frame = NSRect(handle.frame) else { return panel.orderOut(nil) }
    picture.update(from: handle)
    if panel.frame != frame { panel.setFrame(frame, display: true) }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }
}
