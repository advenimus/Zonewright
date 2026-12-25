import AppKit

/// Darkens each display with a panel of Zonewright's own, kept directly behind one window. Moving or
/// resizing that window changes nothing, as each panel covers its whole display.
@MainActor
final class MacDimmer {
  private var panels: [DimPanel] = []

  nonisolated init() {}

  func dim(_ dimming: Dimming?) -> Bool {
    guard let dimming, ServerWindow.find(dimming.window)?.isOnScreen == true else {
      close()
      return false
    }
    fitToDisplays()
    let color = NSColor.black.withAlphaComponent(dimming.strength)
    for panel in panels where panel.backgroundColor != color { panel.backgroundColor = color }
    // Ordering again only when something has come between keeps the screen still.
    if !arePanelsDirectlyBehind(dimming.window) {
      for panel in panels { panel.order(.below, relativeTo: Int(dimming.window.rawValue)) }
    }
    return true
  }

  private func close() {
    for panel in panels { panel.close() }
    panels = []
  }

  private func fitToDisplays() {
    let frames = NSScreen.screens.map(\.frame)
    guard panels.map(\.frame) != frames else { return }
    close()
    panels = frames.map(DimPanel.init)
  }

  private func arePanelsDirectlyBehind(_ window: WindowID) -> Bool {
    let order = ServerWindow.ordinaryOnScreen().map(\.id)
    guard let index = order.firstIndex(of: window) else { return false }
    let behind = order.dropFirst(index + 1).prefix(panels.count)
    return Set(behind.map { Int($0.rawValue) }) == Set(panels.map(\.windowNumber))
  }
}

/// At the level of ordinary windows, so that it can sit between them.
private final class DimPanel: NSPanel {
  init(covering frame: NSRect) {
    super.init(
      contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    setFrame(frame, display: false)
    level = .normal
    isOpaque = false
    hasShadow = false
    // Windows that let the pointer through are passed over by hit tests too.
    ignoresMouseEvents = true
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    canHide = false
    animationBehavior = .none
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    setAccessibilityElement(false)
  }

  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }

  /// AppKit would otherwise keep it below the menu bar.
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }
}
