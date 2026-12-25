import AppKit
import DesktopKit
import ZoneModel

/// The icon in the menu bar. It hears of a press and looks pressed while the panel is open.
@MainActor
final class MenuBarIcon: NSObject {
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  /// By the pointer, a key or VoiceOver.
  var onPress: () -> Void = {}
  /// macOS turned to another item of the menu bar.
  var onLeave: () -> Void = {}
  private var looksPressed = false

  override init() {
    super.init()
    if #available(macOS 27, *) {
      item.expandedInterfaceDelegate = self
    } else {
      item.button?.target = self
      item.button?.action = #selector(press)
      // As a menu does, it opens before the button is let go.
      item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
    }
  }

  func show(_ access: Access?) {
    let isOff = access == Access.none
    item.button?.image = NSImage(
      systemSymbolName: isOff ? "rectangle.badge.xmark" : "rectangle.split.3x1",
      accessibilityDescription: isOff ? "Zonewright, access is off" : "Zonewright")
  }

  /// Where the icon is on the display that was clicked.
  var place: ScreenRect? {
    guard let button = item.button, let window = button.window else { return nil }
    let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
    let pointer = NSEvent.mouseLocation
    let clicked = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) }
    let isPressed = NSEvent.pressedMouseButtons != 0
    guard isPressed, let clicked, !clicked.frame.intersects(frame) else {
      return ScreenRect(appKit: frame)
    }
    // Each display has a menu bar with the icon in it, and macOS may tell of only one of them.
    return ScreenRect(
      appKit: NSRect(
        x: pointer.x - frame.width / 2, y: clicked.frame.maxY - frame.height, width: frame.width,
        height: frame.height))
  }

  /// The panel closed for another reason than the icon.
  func release() {
    if #available(macOS 27, *) {
      item.expandedInterfaceSession?.cancel()
    } else {
      setLooksPressed(false)
    }
  }

  @objc private func press() {
    onPress()
  }

  /// Before macOS 27 only a menu keeps the icon pressed by itself.
  func setLooksPressed(_ isPressed: Bool) {
    if #available(macOS 27, *) { return }
    looksPressed = isPressed
    // Once the button is let go, as that ends the look too.
    RunLoop.main.perform(inModes: [.default]) { [weak self] in
      MainActor.assumeIsolated {
        guard let self else { return }
        self.item.button?.highlight(self.looksPressed)
      }
    }
  }
}

@available(macOS 27, *)
extension MenuBarIcon: @MainActor NSStatusItemExpandedInterfaceDelegate {
  func statusItem(
    _ statusItem: NSStatusItem,
    didBegin expandedInterfaceSession: NSStatusItemExpandedInterfaceSession
  ) {
    onPress()
  }

  func statusItemDidEndExpandedInterfaceSession(_ statusItem: NSStatusItem, animated: Bool) {
    onLeave()
  }
}
