import AppKit
import Arranging
import DesktopKit
import SwiftUI
import ZoneModel

/// Hands what the person does with the mouse on a divider to the Arranger.
final class DividerGrip: NSView {
  /// How far one VoiceOver step moves the line.
  private static let step = 20.0

  private let picture: DividerPicture
  private let arranger: Arranger

  init(picture: DividerPicture, arranger: Arranger) {
    self.picture = picture
    self.arranger = arranger
    super.init(frame: .zero)
    let content = NSHostingView(rootView: DividerView(picture: picture))
    // The panel's size comes from the handle, never from what is in it.
    content.sizingOptions = []
    content.autoresizingMask = [.width, .height]
    addSubview(content)
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect],
        owner: self))
    setAccessibilityElement(true)
    setAccessibilityRole(.splitter)
    setAccessibilityLabel("Divider between windows")
    setAccessibilityHelp("Drag, or increase and decrease, to resize the windows on both sides.")
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { nil }

  /// Right or down.
  override func accessibilityPerformIncrement() -> Bool {
    arranger.stepDivider(by: Self.step)
    return true
  }

  override func accessibilityPerformDecrement() -> Bool {
    arranger.stepDivider(by: -Self.step)
    return true
  }

  /// Zonewright is never the app in front, so every press is the first.
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

  /// The picture takes no mouse of its own.
  override func hitTest(_ point: NSPoint) -> NSView? {
    frame.contains(point) ? self : nil
  }

  override func mouseDown(with event: NSEvent) {
    guard let point = event.screenPoint else { return }
    showResizePointer()
    arranger.grabDivider(at: point)
  }

  override func mouseDragged(with event: NSEvent) {
    guard let point = event.screenPoint else { return }
    showResizePointer()
    arranger.dragDivider(to: point)
  }

  override func mouseUp(with event: NSEvent) {
    arranger.releaseDivider()
  }

  override func mouseEntered(with event: NSEvent) { showResizePointer() }

  override func mouseMoved(with event: NSEvent) { showResizePointer() }

  override func mouseExited(with event: NSEvent) { arranger.leaveDivider() }

  private func showResizePointer() {
    switch picture.axis {
    case .vertical: NSCursor.columnResize.set()
    case .horizontal: NSCursor.rowResize.set()
    }
  }
}
