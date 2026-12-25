import DesktopKit
import ZoneModel

extension Arranger {
  /// How soon a key, a click or the pointer on another display is noticed while the zones show.
  private static let timeBetweenHandChecks = Duration.milliseconds(40)
  /// A key pressed or a window dropped this short before the snap key counts as part of the same
  /// typing or drag.
  private static let typingPause = Duration.milliseconds(200)

  /// Listens to the modifier keys only while holding the snap key would show something.
  func watchForHeldSnapKey() {
    if !holdPreview.isOn || dragging.events == nil {
      hold.keyChanges?.cancel()
      hold.keyChanges = nil
      hold.keys = []
      stopHoldPreview()
    } else if hold.keyChanges == nil {
      let changes = desktop.modifierKeyChanges
      hold.keyChanges = Task { [weak self] in
        for await held in changes { self?.heldKeysChanged(to: held) }
      }
    }
  }

  /// Any change ends the preview. Only the snap key going down with no other key begins one, so
  /// letting go of the other keys of a shortcut does not.
  private func heldKeysChanged(to held: HeldKeys) {
    let earlier = hold.keys
    hold.keys = held.keys
    stopHoldPreview()
    if earlier.isEmpty, held.keys == dragKeys.snap, !isForDrag(held) {
      startHoldPreview(since: held.since)
    }
  }

  /// The button alone does not tell, as it can be up again by the time the key is heard.
  private func isForDrag(_ held: HeldKeys) -> Bool {
    if drag != nil || dragging.lostRelease != nil { return true }
    guard let ended = dragging.pressEnded else { return false }
    return held.since - ended < Self.typingPause
  }

  private func startHoldPreview(since began: ContinuousClock.Instant) {
    let delay = Duration.seconds(holdPreview.delay)
    let snapKey = dragKeys.snap
    hold.preview = Task { [weak self, desktop] in
      // Presses on Zonewright's own windows are not heard as drags are.
      guard await desktop.handState()?.isButtonDown == false else { return }
      try? await Task.sleep(until: began + delay)
      while !Task.isCancelled, let hand = await desktop.handState(), hand.keys == snapKey,
        !hand.isButtonDown, hand.timeSinceLastPress > .now - began + Self.typingPause
      {
        self?.showHeldPreview(under: hand.pointer)
        try? await Task.sleep(for: Self.timeBetweenHandChecks)
      }
      if !Task.isCancelled { self?.stopHoldPreview() }
    }
  }

  /// The Space, and so the layout, may change while the key is held.
  private func showHeldPreview(under pointer: ScreenPoint) {
    guard !Task.isCancelled, let watch = hold.preview,
      let display = displays.first(where: { $0.bounds.contains(pointer) })
    else { return }
    guard let layout = layout(for: display) else {
      if preview?.end == watch {
        preview = nil
        showDrag()
      }
      return
    }
    guard
      preview?.end != watch || preview?.display != display.id || preview?.layout != layout.id
        || preview?.displays != displays
    else { return }
    // It takes the place of a preview asked for from the settings.
    if preview?.end != watch { preview?.end.cancel() }
    preview = LayoutPreview(
      layout: layout.id, display: display.id, displays: displays, end: watch)
    showDrag()
  }

  private func stopHoldPreview() {
    guard let watch = hold.preview else { return }
    watch.cancel()
    hold.preview = nil
    if preview?.end == watch { endPreview() }
  }
}
