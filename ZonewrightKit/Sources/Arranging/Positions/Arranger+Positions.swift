import DesktopKit
import ZoneModel

extension Arranger {
  func moveFocusedWindow(to position: FixedPosition) async -> Outcome {
    switch position {
    case .restoreLast: await restoreFocusedWindow()
    case .leftHalf: await moveFocusedWindow(toHalf: position, along: .left)
    case .rightHalf: await moveFocusedWindow(toHalf: position, along: .right)
    case .topHalf: await moveFocusedWindow(toHalf: position, along: .top)
    case .bottomHalf: await moveFocusedWindow(toHalf: position, along: .bottom)
    case .firstThird: await placeFocusedWindow { _, area in area.part(.first) }
    case .centerThird: await placeFocusedWindow { _, area in area.part(.center) }
    case .lastThird: await placeFocusedWindow { _, area in area.part(.last) }
    case .fill: await placeFocusedWindow { _, area in area.inner }
    case .almostMaximize: await placeFocusedWindow { _, area in area.inner.almostMaximized }
    case .center: await placeFocusedWindow { window, area in window.frame.centered(in: area.inner) }
    case .maximizeHeight:
      await placeFocusedWindow { window, area in window.frame.maximizedHeight(in: area.inner) }
    case .maximizeWidth:
      await placeFocusedWindow { window, area in window.frame.maximizedWidth(in: area.inner) }
    case .larger: await resizeFocusedWindow { frame, area in frame.larger(in: area) }
    case .smaller: await resizeFocusedWindow { frame, area in frame.smaller(in: area) }
    }
  }

  private func restoreFocusedWindow() async -> Outcome {
    await actOnFocusedWindow { window, snapshot in
      if takesBackFill(from: window, in: snapshot) { return await undoFill(in: snapshot) }
      guard let free = freeFrames.freeFrame(of: window) else { return .nothingToDo(.noFreeFrame) }
      let frame = snapshot.displays.reachable(free, from: window)
      let results = await move([Placement(window: window.id, frame: frame)], for: .restoring)
      return outcome(of: results[0], for: window.id)
    }
  }

  /// What came of giving a held window its free size back.
  func restored(_ window: WindowID, with result: PlacementResult) -> Outcome {
    switch result {
    case .placed, .adjusted, .gone: freeFrames.forget(window)
    // Kept, so the person can try again.
    case .refused, .superseded, .needsAccess: break
    }
    return outcome(of: result, for: window)
  }
}

extension [Display] {
  /// The frame, or when no display shows any of it, the same size on the window's display.
  func reachable(_ frame: ScreenRect, from window: Window) -> ScreenRect {
    guard !contains(where: { $0.usableArea.overlap(with: frame) > 0 }),
      let display = display(holding: window.frame)
    else { return frame }
    return frame.moved(inside: display.usableArea)
  }
}
