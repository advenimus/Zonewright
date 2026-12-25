import DesktopKit
import ZoneModel

extension Arranger {
  /// As long as a placement waits for a window to stop changing.
  private static let looksThatMustAgree = 11
  private static let mostLooks = 50

  // MARK: The person

  /// The person pressed the button on the handle that is shown.
  public func grabDivider(at point: ScreenPoint) {
    dividers.rest?.cancel()
    dividers.rest = nil
    if dividers.drag != nil {
      dividers.drag?.grabAgain(at: point)
    } else if let found = dividers.found, dividerHandle != nil {
      let drag = DividerDrag(
        found, at: point, smallest: smallestSizes.lengths(across: found.divider.axis))
      dividers.drag = drag
      turns.enqueue { await self.resizeWindows() }
    }
    dividers.lostRelease?.cancel()
    dividers.lostRelease = onLostRelease { $0.releaseDivider() }
    showDraggedHandle()
    dividers.news?.yield()
  }

  public func dragDivider(to point: ScreenPoint) {
    dividers.pointer = point
    dividers.drag?.movePointer(to: point)
    showDraggedHandle()
    dividers.news?.yield()
  }

  public func releaseDivider() {
    dividers.lostRelease?.cancel()
    dividers.lostRelease = nil
    dividers.drag?.release()
    showDraggedHandle()
    dividers.news?.yield()
  }

  private func showDraggedHandle() {
    guard let drag = dividers.drag, !drag.isStopped, !drag.isLeft else { return }
    if drag.handle != dividerHandle { dividerHandle = drag.handle }
  }

  /// The button went down somewhere else. Nothing is asked of the windows at the line until
  /// `resumeDivider`.
  func pressBesideDivider(at point: ScreenPoint) {
    dividers.pointer = point
    turnFromDivider()
    dividers.drag?.putOnHold()
  }

  /// The person went on to something else, so the handle goes. Windows at a line that was let go still
  /// come to rest.
  func turnFromDivider() {
    if dividers.drag?.isReleased == true {
      dividers.drag?.leave()
      dividerHandle = nil
    } else {
      hideDivider()
    }
  }

  func isAtDraggedDivider(_ window: WindowID) -> Bool {
    dividers.drag?.found.divider.has(window) == true
  }

  func resumeDivider() {
    dividers.drag?.goOn()
    dividers.news?.yield()
  }

  // MARK: The windows

  /// Takes one turn among the commands for the whole drag, so a command given meanwhile finds the
  /// windows at rest and has the last word.
  private func resizeWindows() async -> Outcome {
    let (news, feed) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
    dividers.news = feed
    await stopIfWindowsChanged()
    let windows = dividers.drag?.found.windows ?? []
    freeFrames.beginDividing(windows)
    var waiting = news.makeAsyncIterator()
    while let drag = dividers.drag {
      // A window may just have shown how small it gets.
      showDraggedHandle()
      startSteps()
      if dividers.drag?.isWaitingForApps == true || drag.isWaitingForPerson {
        await waiting.next()
      } else if drag.isStopped || drag.windowsNotAtRest.isEmpty {
        break
      } else {
        await settleWindows(of: drag)
      }
    }
    freeFrames.endDividing(windows)
    await finishDividerDrag()
    return .done
  }

  /// A command that was still running when the line was taken hold of may have moved them, or may yet
  /// do so, as its turn ends before they have settled.
  private func stopIfWindowsChanged() async {
    for window in dividers.drag?.found.windows ?? [] { _ = await frameOnceInPlace(of: window.id) }
    let snapshot = await desktop.snapshot()
    let isUnchanged = dividers.drag?.found.windows.allSatisfy(snapshot.windows.contains)
    if isUnchanged == false { hideDivider() }
  }

  /// macOS also tells of changes that leave every display as it was, such as in its brightness range.
  func hideDividerIfDisplaysDiffer() async {
    guard dividers.found != nil || dividers.drag != nil else { return }
    let displays = await desktop.snapshot().displays
    let before = dividers.drag?.found.displays ?? dividers.found?.displays
    if let before, !before.haveSameAreas(as: displays) { hideDivider() }
  }

  private func startSteps() {
    while let step = dividers.drag?.beginStep() {
      Task {
        await take(step)
        dividers.news?.yield()
      }
    }
  }

  private func take(_ step: DividerDrag.Step) async {
    let window = step.window.id
    let result = await desktop.resizeHeld(
      Placement(window: window, frame: step.frame), keeping: step.keptEdge)
    switch result {
    case .placed: finish(step, at: step.frame)
    case .adjusted(let frame):
      // A slow app may only not be done yet, which must not count as its window's smallest size.
      let isTooLong = dividers.drag?.isTooLong(frame, askedFor: step.frame) == true
      let settled = isTooLong ? await stillFrames(of: [window])[window] : nil
      finish(step, at: settled ?? frame)
    case .refused: dividers.drag?.refuse(step)
    case .gone, .superseded:
      dividers.drag?.refuse(step)
      hideDivider()
    case .needsAccess(let app):
      dividers.drag?.refuse(step)
      hideDivider()
      _ = askForAccess(to: app, of: window)
    }
  }

  private func finish(_ step: DividerDrag.Step, at frame: ScreenRect) {
    remember(step.window.id, askedFor: step.frame, at: frame)
    tellDrags(of: step.window.id, placedAt: frame)
    dividers.drag?.finish(step, at: frame)
  }

  private func remember(_ window: WindowID, askedFor asked: ScreenRect, at taken: ScreenRect) {
    freeFrames.divided(window, askedFor: asked, at: taken)
    smallestSizes.learn(from: taken, of: window, askedFor: asked)
  }

  private func settleWindows(of drag: DividerDrag) async {
    let resting = drag.windowsNotAtRest
    let frames = await stillFrames(of: resting.map(\.window.id))
    // The person may have taken hold of a window meanwhile, and where it is now says nothing.
    guard let drag = dividers.drag, !drag.isStopped, !drag.isOnHold else { return }
    for (window, asked) in resting {
      // Closed.
      guard let frame = frames[window.id] else { return hideDivider() }
      remember(window.id, askedFor: asked, at: frame)
      dividers.drag?.settle(window.id, at: frame, askedFor: asked)
    }
  }

  /// Where windows are once none of them has changed for a while, or after a second at most.
  private func stillFrames(of windows: [WindowID]) async -> [WindowID: ScreenRect] {
    var frames = await currentFrames(of: windows)
    var agreeing = 1
    for _ in 1..<Self.mostLooks where agreeing < Self.looksThatMustAgree {
      try? await Task.sleep(for: Self.pauseBetweenLooks)
      let latest = await currentFrames(of: windows)
      agreeing = latest == frames ? agreeing + 1 : 1
      frames = latest
    }
    return frames
  }

  private func currentFrames(of windows: [WindowID]) async -> [WindowID: ScreenRect] {
    var frames: [WindowID: ScreenRect] = [:]
    for window in windows { frames[window] = await desktop.frame(of: window) }
    return frames
  }

  private func finishDividerDrag() async {
    let wasStopped = dividers.drag?.isStopped == true
    dividers.drag = nil
    dividers.found = nil
    dividers.news = nil
    if !wasStopped { await keepHandleUnderPointer() }
  }
}
