import AppKit
import DesktopKit

/// Only notes the clicks on its green button, as going full screen would take the Mac to another Space.
final class GreenButtonWindow: NSWindow {
  private(set) var clicks: [ModifierKeys] = []

  override init(
    contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing: NSWindow.BackingStoreType,
    defer flag: Bool
  ) {
    super.init(contentRect: contentRect, styleMask: style, backing: backing, defer: flag)
    let button = standardWindowButton(.zoomButton)
    button?.target = self
    button?.action = #selector(noteClick)
  }

  @objc private func noteClick() {
    clicks.append(ModifierKeys(NSApplication.shared.currentEvent?.modifierFlags ?? []))
  }
}
