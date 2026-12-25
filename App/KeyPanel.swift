import AppKit

/// Takes the keys a person presses while the app in front stays in front, so its window keeps its
/// place as the one to come back to.
final class KeyPanel: NSPanel {
  /// Hears of each key ahead of the views, which would keep the arrows and Escape to themselves.
  /// Returns whether it acted on it.
  var onKey: (NSEvent) -> Bool = { _ in false }
  /// Hears that the keys go elsewhere now, as after a click outside.
  var onResignKey: () -> Void = {}

  init(title: String) {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    level = .statusBar
    self.title = title
    backgroundColor = .clear
    isOpaque = false
    hasShadow = true
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    canHide = false
    animationBehavior = .utilityWindow
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
  }

  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  override func sendEvent(_ event: NSEvent) {
    if event.type == .keyDown, onKey(event) { return }
    super.sendEvent(event)
  }

  /// Keys with Command come here first, and would go on to the menu of the app.
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    onKey(event) || super.performKeyEquivalent(with: event)
  }

  /// Keys it does not act on are dropped without a beep.
  override func keyDown(with event: NSEvent) {}

  override func resignKey() {
    super.resignKey()
    onResignKey()
  }
}
