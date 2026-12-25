import DesktopKit
import ZoneModel

/// A window that was let go and is about to be placed.
struct PendingDrop {
  /// As it was let go, but for what commands have done to the window since.
  var drag: WindowDrag
  /// Waits until the window can be placed, and says what is then known of the drag.
  let settling: Task<WindowDrag, Never>
  let placing: Task<Outcome, Never>

  func cancel() {
    settling.cancel()
    placing.cancel()
  }
}

extension Arranger {
  /// An app may still move its window for a moment after the button is let go, and would undo a
  /// placement made before that. So the window is placed once its frame has stayed the same for a
  /// tenth of a second, which is not felt as a delay, or after a second at most. A window that has
  /// not moved yet gets up to a second to do so first.
  static let pauseBetweenLooks = Duration.milliseconds(20)
  private static let looksThatMustAgree = 6
  private static let mostLooks = 50

  /// The button was let go. A click drops nothing itself, but whatever was still to be done to the
  /// window when the button went down is done now.
  func letGo() {
    guard let ended = drag else { return }
    let standing = ended.isClick ? dragging.interruptedDrop : ended
    endDrag()
    if let standing { drop(standing) }
  }

  /// The drop takes its place in line at once, so a command given while the window settles comes after
  /// it and has the last word.
  private func drop(_ drag: WindowDrag) {
    guard drag.mayDrop else { return }
    let window = drag.window
    let settling = Task { await settled(drag) }
    let placing = turns.enqueue {
      let outcome = await self.place(settling.value)
      // Once cancelled, what is kept for this window belongs to a later drop.
      if !Task.isCancelled { self.dragging.pendingDrops[window] = nil }
      return outcome
    }
    dragging.pendingDrops[window] = PendingDrop(drag: drag, settling: settling, placing: placing)
  }

  private func settled(_ drag: WindowDrag) async -> WindowDrag {
    let decided = await decided(drag)
    guard let drop = decided.drop else { return decided }
    // A slow app may have yet to make the last move, which would come after the placement.
    await dragging.carries[drop.window]?.task.value
    if let frame = drop.frameBeforeMove { await waitUntilMoved(drop.window, from: frame) }
    await waitUntilStill(drop.window)
    return decided
  }

  private func place(_ drag: WindowDrag) async -> Outcome {
    guard !Task.isCancelled, let drop = drag.drop else { return .nothingToDo(.cancelled) }
    switch drop.landing {
    case .zones(let target):
      return reported(
        await snap(
          drop.window, to: Array(target.zones), on: target.display, keeping: drag.freeFrame))
    case .edge(let target):
      return reported(
        await snap(drop.window, to: target.part, on: target.display, keeping: drag.freeFrame))
    case .freeSize:
      return await unsnapDropped(drag)
    }
  }

  private func reported(_ outcome: Outcome) -> Outcome {
    if outcome != .nothingToDo(.cancelled) { onDrop(outcome) }
    return outcome
  }

  /// A quick drag can end before it was clear whether it moves the window.
  private func decided(_ drag: WindowDrag) async -> WindowDrag {
    var drag = drag
    guard !drag.isMoving else { return drag }
    await look(at: &drag)
    guard !drag.isMoving, drag.mayHaveBegunInTitleArea else { return drag }
    if let question = drag.titleAreaQuestion {
      drag.hear(beganInTitleArea: await question.value)
    } else {
      drag.hear(beganInTitleArea: await desktop.isTitleArea(drag.pressedPart, of: drag.window))
    }
    // The app may have moved the window before it answered, away from where the drag began.
    await look(at: &drag)
    return drag
  }

  func look(at drag: inout WindowDrag) async {
    guard let frame = await frameOnceInPlace(of: drag.window) else { return }
    if let dropped = dragging.pendingDrops[drag.window]?.drag, dropped.id == drag.id {
      drag.hear(placedAt: dropped.restingFrame)
    }
    drag.see(windowAt: frame)
  }

  /// Waits for a command that is moving the window. Nil when the window or the wait is over.
  func frameOnceInPlace(of window: WindowID) async -> ScreenRect? {
    var frame = await desktop.frame(of: window)
    while isUnderWay(window) {
      try? await Task.sleep(for: Self.pauseBetweenLooks)
      guard !Task.isCancelled else { return nil }
      frame = await desktop.frame(of: window)
    }
    return frame
  }

  /// The person has taken hold of the window again, so it is no longer ours to place.
  func cancelDrop(of window: WindowID) -> PendingDrop? {
    let cancelled = dragging.pendingDrops.removeValue(forKey: window)
    cancelled?.cancel()
    return cancelled
  }

  /// A command gives the window another place, so a click must not bring back the drop it interrupted.
  func forgetInterruptedDrop(of window: WindowID) {
    if dragging.interruptedDrop?.window == window { dragging.interruptedDrop = nil }
  }

  private func waitUntilMoved(_ window: WindowID, from start: ScreenRect) async {
    for _ in 1..<Self.mostLooks {
      guard !Task.isCancelled, await desktop.frame(of: window) == start else { return }
      try? await Task.sleep(for: Self.pauseBetweenLooks)
    }
  }

  func waitUntilStill(_ window: WindowID) async {
    var frame = await desktop.frame(of: window)
    var agreeing = 1
    for _ in 1..<Self.mostLooks where agreeing < Self.looksThatMustAgree {
      try? await Task.sleep(for: Self.pauseBetweenLooks)
      guard !Task.isCancelled else { return }
      let latest = await desktop.frame(of: window)
      agreeing = latest == frame ? agreeing + 1 : 1
      frame = latest
    }
  }
}
