import AppKit
import ZoneModel

/// Keeps the menu of a green button from opening, with a panel no one sees over the button.
///
/// AppKit opens the menu in the button's own app, a while after the pointer came onto the button. Under
/// the panel the app is told that the pointer has left, and gives up waiting.
@MainActor
final class GreenButtonCover {
  /// Kept, as macOS goes on sending the panel what follows a press on it.
  private lazy var panel = CoverPanel()

  nonisolated init() {}

  func cover(_ button: GreenButton?) {
    if let button, let frame = NSRect(button.frame) {
      panel.setFrame(frame, display: false)
      panel.orderFrontRegardless()
    } else {
      panel.orderOut(nil)
    }
    CATransaction.flush()
  }
}

/// Makes way for a press on it, and passes the press on to what is then there.
private final class CoverPanel: NSPanel {
  /// Many times what macOS takes.
  private static let longestWaitToClear = Duration.milliseconds(500)
  private static let checkPause = Duration.milliseconds(2)
  /// Tells the events that this panel sends from those of a person.
  private static let ownMark: Int64 = 0x5A57

  /// What came since the press, until the panel is out of the way.
  private var waiting: [CGEvent]?

  init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    level = .popUpMenu
    backgroundColor = .clear
    isOpaque = false
    hasShadow = false
    // Set outright, macOS no longer lets the mouse through where the panel is see-through.
    ignoresMouseEvents = false
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    canHide = false
    animationBehavior = .none
    collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenNone]
    setAccessibilityElement(false)
  }

  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }

  /// AppKit would otherwise keep it below the menu bar.
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }

  override func sendEvent(_ event: NSEvent) {
    // One that came back would go round forever.
    guard event.cgEvent?.getIntegerValueField(.eventSourceUserData) != Self.ownMark else { return }
    switch event.type {
    case .leftMouseDown:
      waiting = []
      passOn(event)
      orderOut(nil)
      CATransaction.flush()
      Task { await passOnOnceClear() }
    case .leftMouseDragged, .leftMouseUp: passOn(event)
    default: super.sendEvent(event)
    }
  }

  private func passOn(_ event: NSEvent) {
    guard let new = event.cgEvent.flatMap(Self.renewed) else { return }
    if waiting == nil { new.post(tap: .cgSessionEventTap) } else { waiting?.append(new) }
  }

  /// A copy would still name this panel as its target, and macOS would bring it back here.
  private static func renewed(_ event: CGEvent) -> CGEvent? {
    let new = CGEvent(
      mouseEventSource: CGEventSource(stateID: .privateState), mouseType: event.type,
      mouseCursorPosition: event.location, mouseButton: .left)
    new?.flags = event.flags
    let clicks = event.getIntegerValueField(.mouseEventClickState)
    new?.setIntegerValueField(.mouseEventClickState, value: clicks)
    new?.setIntegerValueField(.eventSourceUserData, value: ownMark)
    return new
  }

  /// macOS does not tell when a panel that was ordered out no longer takes presses.
  private func passOnOnceClear() async {
    let began = ContinuousClock.now
    while isHit, .now - began < Self.longestWaitToClear {
      try? await Task.sleep(for: Self.checkPause)
    }
    if isHit {
      Log.desktop.error("A press on a green button could not be passed on.")
    } else {
      for event in waiting ?? [] { event.post(tap: .cgSessionEventTap) }
    }
    waiting = nil
  }

  private var isHit: Bool {
    guard let press = waiting?.first else { return false }
    let hit = ServerWindow.hit(at: ScreenPoint(press.location))
    return hit == WindowID(rawValue: UInt32(clamping: windowNumber))
  }
}
