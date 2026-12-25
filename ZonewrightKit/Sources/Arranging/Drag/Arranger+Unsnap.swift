import DesktopKit
import ZoneModel

extension Arranger {
  /// Gives the window being dragged its free size back, when it is time to. It takes its turn among
  /// the commands, so a drop that follows finds it done.
  func unsnapDraggedWindow() {
    guard drag?.shouldUnsnap() == true, let dragging = drag else { return }
    turns.enqueue { await self.unsnapHeldWindow(of: dragging) }
  }

  private func unsnapHeldWindow(of dragging: WindowDrag) async -> Outcome {
    _ = await frameOnceInPlace(of: dragging.window)
    // The button may have been let go while this waited, and the drop then sees to the size. The
    // frame is worked out only now, as the pointer may have moved on.
    guard drag?.id == dragging.id, let frame = drag?.beginUnsnap() else {
      return .nothingToDo(.cancelled)
    }
    let window = dragging.window
    self.dragging.carries[window]?.next = nil
    let result = await desktop.placeHeld(Placement(window: window, frame: frame))
    // Done once, as a hand that never rests would make every correction late.
    if result.isPlaced, let corrected = await correction(of: dragging, askedFor: frame) {
      _ = await desktop.placeHeld(Placement(window: window, frame: corrected))
    }
    if drag?.id == dragging.id {
      drag?.endUnsnap(isDone: result.isPlaced)
      carryGrabbedWindow()
    }
    return restored(window, with: result)
  }

  /// The pointer may have moved on before the app gave the window its frame, and the drag then moves
  /// it on from there, beside the pointer.
  private func correction(
    of dragging: WindowDrag, askedFor asked: ScreenRect
  ) async -> ScreenRect? {
    guard drag?.id == dragging.id, drag?.unsnappedFrame != asked,
      let taken = await desktop.frame(of: dragging.window), drag?.id == dragging.id
    else { return nil }
    return drag?.correction(ofWindowAt: taken)
  }

  /// For a drag that ended before the window could be given its free size on the way: a quick one,
  /// or one whose app moves the window only after the button is let go.
  func unsnapDropped(_ drag: WindowDrag) async -> Outcome {
    var drag = drag
    await look(at: &drag)
    // Nil if the window did not move after all, or changed its size.
    guard !Task.isCancelled, let frame = drag.unsnappedFrame else {
      return .nothingToDo(.cancelled)
    }
    let results = await move([Placement(window: drag.window, frame: frame)], for: .restoring)
    return outcome(of: results[0], for: drag.window)
  }
}

extension PlacementResult {
  fileprivate var isPlaced: Bool {
    switch self {
    case .placed, .adjusted: true
    case .refused, .superseded, .needsAccess, .gone: false
    }
  }
}
