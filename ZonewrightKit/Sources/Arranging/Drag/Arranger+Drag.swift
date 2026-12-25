import DesktopKit
import ZoneModel

extension Arranger {
  func startFollowingDrags() {
    guard dragging.events == nil else { return }
    let input = desktop.input
    dragging.input = input
    dragging.events = Task { [weak self] in
      for await event in input { await self?.handle(event) }
    }
    watchForDividers()
    watchForGreenButtons()
    watchForHeldSnapKey()
    watchForNewWindows()
  }

  func stopFollowingDrags() {
    dragging.events?.cancel()
    dragging.events = nil
    stopWatchingForLostRelease()
    endDrag()
    dragging.input?.grabWindows(with: nil)
    dragging.input = nil
    watchForDividers()
    watchForGreenButtons()
    watchForHeldSnapKey()
    watchForNewWindows()
  }

  private func handle(_ event: InputEvent) async {
    switch event {
    case .pointerDown(let point, _):
      watchForLostRelease()
      // These are presses in other apps, so outside the palette.
      closePalette()
      pressNearGreenButtons(at: point)
      pressBesideDivider(at: point)
      await beginDrag(at: point)
      resumeDividerUnlessHeld()
      lookForFocusChange()
    case .pointerDragged(let point, let keys):
      continueDrag(to: point, holding: keys)
      carryGrabbedWindow()
      if drag?.shouldLook(at: now()) == true { await lookAtDraggedWindow() }
      unsnapDraggedWindow()
      askAboutTitleArea()
    case .pointerUp(let point, let keys):
      continueDrag(to: point, holding: keys)
      carryGrabbedWindow()
      endPress()
    case .dragCancelled:
      stopSnapping()
    case .windowGrabbed(let window, let point, _):
      stopWatchingForLostRelease()
      closePalette()
      bringForward(window)
      pressNearGreenButtons(at: point)
      pressBesideDivider(at: point)
      await beginDrag(at: point, grabbing: window)
      resumeDividerUnlessHeld()
    }
  }

  private func endPress() {
    stopWatchingForLostRelease()
    dragging.pressEnded = .now
    letGo()
    resumeDivider()
    lookForFocusChange()
  }

  /// Where and with which keys the button was let go is not known then, so nothing snaps.
  private func watchForLostRelease() {
    dragging.lostRelease?.cancel()
    dragging.lostRelease = onLostRelease {
      $0.stopSnapping()
      $0.endPress()
    }
  }

  private func stopWatchingForLostRelease() {
    dragging.lostRelease?.cancel()
    dragging.lostRelease = nil
  }

  /// A window at the line that is dragged stays on hold until it is clear what the press does.
  private func resumeDividerUnlessHeld() {
    if drag.map({ isAtDraggedDivider($0.window) }) != true { resumeDivider() }
  }

  private func beginDrag(at point: ScreenPoint, grabbing grabbed: WindowID? = nil) async {
    endDrag()
    // A snapshot does not tell of a panel above its windows, which the press goes to instead.
    var hit = grabbed
    if hit == nil { hit = await desktop.windowHit(at: point) }
    let snapshot = await desktop.snapshot()
    guard !Task.isCancelled, let window = snapshot.windows.first(where: { $0.id == hit })
    else { return }
    let cancelled = cancelDrop(of: window.id)?.drag
    dragging.interruptedDrop = cancelled
    freeFrames.beginPress(on: window)
    endPreview()
    guard !library.ignores(window.app) else { return }
    drag = WindowDrag(
      of: window, at: point,
      freeFrame: freeFrames.freeFrame(of: window) ?? cancelled?.freeFrame,
      unsnaps: snapSettings.restoresSize,
      over: snapshot.displays.map {
        .init(display: $0, layout: layout(for: $0), spacing: snapSettings.spacing)
      },
      keys: dragKeys, snapsAtEdges: snapSettings.snapsAtEdges,
      grabbedWith: grabbed == nil ? nil : dragChord?.keys ?? [], now: now())
  }

  private func continueDrag(to point: ScreenPoint, holding keys: ModifierKeys) {
    drag?.movePointer(to: point, holding: keys, at: now())
    if drag?.hasBegun == true, dragging.rest == nil { watchForRest() }
    if drag?.timeLeftAtEdge(at: now()) != nil, dragging.edgeRest == nil { watchForRestAtEdge() }
    // Taken hold of, the window is no longer the divider's to resize. A click leaves it as it was.
    if let drag, !drag.isClick, isAtDraggedDivider(drag.window) { hideDivider() }
    showDrag()
  }

  /// A pointer that rests sends no events, so what they would have led to is done once without them.
  private func watchForRest() {
    dragging.rest = Task { [weak self] in
      try? await Task.sleep(for: WindowDrag.timeWithoutMotion)
      guard !Task.isCancelled else { return }
      await self?.lookAtDraggedWindow()
      self?.unsnapDraggedWindow()
      self?.askAboutTitleArea()
    }
  }

  /// As above, for a window that snaps at the edge of a display.
  private func watchForRestAtEdge() {
    dragging.edgeRest = Task { [weak self] in
      while let left = self.flatMap({ $0.drag?.timeLeftAtEdge(at: $0.now()) }) {
        try? await Task.sleep(for: max(left, .milliseconds(5)))
        guard !Task.isCancelled else { return }
        await self?.lookAtEdge()
        guard !Task.isCancelled else { return }
      }
      self?.dragging.edgeRest = nil
    }
  }

  private func lookAtEdge() async {
    drag?.lookAtEdge(at: now())
    guard drag?.timeLeftAtEdge(at: now()) == nil else { return }
    showDrag()
    await lookAtDraggedWindow()
    askAboutTitleArea()
  }

  func lookAtDraggedWindow() async {
    guard let looking = drag else { return }
    let frame = await desktop.frame(of: looking.window)
    guard drag?.id == looking.id else { return }
    guard let frame else { return endDrag() }
    guard !isUnderWay(looking.window) else { return }
    drag?.see(windowAt: frame)
    showDrag()
  }

  /// The app may take a second to answer, and the person's input goes on being followed meanwhile.
  private func askAboutTitleArea() {
    guard drag?.shouldAskAboutTitleArea(at: now()) == true, let asking = drag else { return }
    drag?.titleAreaQuestion = Task {
      let answer = await desktop.isTitleArea(asking.pressedPart, of: asking.window)
      if drag?.id == asking.id {
        drag?.hear(beganInTitleArea: answer)
        showDrag()
      }
      return answer
    }
  }

  /// macOS also tells of changes that leave every display as it was, such as in its brightness range.
  func stopSnappingIfDisplaysDiffer() async {
    guard let dragging = drag else { return }
    let displays = await desktop.snapshot().displays
    if drag?.id == dragging.id, !dragging.isOver(displays) { stopSnapping() }
  }

  /// A change to the layouts, or to what a display uses, reaches a drag in progress at once.
  func layoutsDidChange() {
    closePalette()
    closeGreenPicker()
    drag?.use { layout(for: $0) }
    showDrag()
  }

  private func stopSnapping() {
    drag?.stopSnapping()
    showDrag()
  }

  /// The frame to go back to of a window that is being dragged out of its zone.
  func freeFrameOfDragged(_ window: WindowID) -> ScreenRect? {
    guard let drag, drag.window == window, drag.isMoving else { return nil }
    return drag.freeFrame
  }

  func endDrag() {
    dragging.rest?.cancel()
    dragging.rest = nil
    dragging.edgeRest?.cancel()
    dragging.edgeRest = nil
    drag = nil
    dragging.interruptedDrop = nil
    showDrag()
  }

  /// Shows the drag, or else the preview. Most pointer moves change nothing here, and observers hear
  /// only of real changes.
  func showDrag() {
    let dragged = drag?.overlays ?? []
    let latest = drag == nil ? previewOverlays : dragged
    let hasNewTarget = latest.hasNewTarget(since: overlays)
    // Escape has something to cancel only while a drag has zones, shown or not.
    dragging.input?.listenForEscape(!dragged.isEmpty)
    overlays = latest
    if hasNewTarget { onNewTarget() }
  }
}
