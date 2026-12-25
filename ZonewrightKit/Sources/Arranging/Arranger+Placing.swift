import DesktopKit
import Foundation
import ZoneModel

extension Arranger {
  /// Moves windows into place and remembers the frames they had while free. Every command that puts a
  /// window into a zone or position goes through here. Each window is as it was before the move.
  ///
  /// `kept` holds the free frames of windows that a drag has just taken out of their zones. `freeing`
  /// and `correction` are as for `move`.
  func place(
    _ moves: [(window: Window, frame: ScreenRect)], for purpose: MovePurpose = .placing,
    keeping kept: [WindowID: ScreenRect] = [:], freeing: Set<WindowID> = [],
    correction: ([PlacementResult]) -> [Placement] = { _ in [] }
  ) async -> [PlacementResult] {
    await forgetClosedWindows()
    for (window, _) in moves {
      freeFrames.beginPlacing(window, keeping: kept[window.id] ?? freeFrameOfDragged(window.id))
    }
    let displays = await desktop.snapshot().displays
    return await move(
      moves.map {
        Placement(
          window: $0.window.id, frame: $0.frame, margin: snapSettings.spacing.margin)
      }, for: purpose, freeing: freeing,
      zones: { frame in
        displays.display(holding: frame).map { self.zonedArea(of: $0).zones(making: frame) } ?? []
      },
      correction: correction)
  }

  func forgetClosedWindows() async {
    let known = freeFrames.windows.union(smallestSizes.windows)
    let open = await desktop.openWindows(among: known)
    for window in known.subtracting(open) {
      freeFrames.forget(window)
      smallestSizes.forget(window)
    }
  }

  /// Moves windows for a command, even one the person is holding just then.
  ///
  /// The turn of the command ends as soon as the windows have been asked, so the next command can
  /// already plan from where they were asked to go. If it moves one of them again, its move takes over
  /// and also sees to what is remembered of the window. That is why nothing after this may move a
  /// window. `correction` may: it is given the results, and says where to put windows instead. It is
  /// left out for a window that a later command has taken over. `zones` says which ones a frame is made
  /// up of. Those in `freeing` go back to being free, whatever the purpose of the rest.
  func move(
    _ placements: [Placement], for purpose: MovePurpose, freeing: Set<WindowID> = [],
    zones: (ScreenRect) -> [ZoneID] = { _ in [] },
    correction: ([PlacementResult]) -> [Placement] = { _ in [] }
  ) async -> [PlacementResult] {
    let id = UUID()
    for placement in placements {
      forgetInterruptedDrop(of: placement.window)
      movesUnderWay[placement.window] = MoveUnderWay(
        id: id, place: AskedPlace(frame: placement.frame, zones: zones(placement.frame)),
        hasForerunner: isUnderWay(placement.window))
    }
    let settling = await desktop.beginPlacing(placements)
    Turn.current?.end()
    var results = await settling.value
    learnSmallestSizes(from: results, of: placements)
    let corrections = correction(results).filter { movesUnderWay[$0.window]?.id == id }
    if !corrections.isEmpty {
      let corrected = await correct(corrections)
      results = zip(placements, results).map { corrected[$0.window] ?? $1 }
    }
    for (placement, result) in zip(placements, results) {
      await finishMove(
        id, of: placement, for: freeing.contains(placement.window) ? .restoring : purpose,
        with: result)
    }
    return results
  }

  private func correct(_ placements: [Placement]) async -> [WindowID: PlacementResult] {
    for placement in placements {
      movesUnderWay[placement.window]?.place = AskedPlace(frame: placement.frame)
      movesUnderWay[placement.window]?.hasForerunner = true
      movesUnderWay[placement.window]?.isCorrected = true
    }
    let results = await desktop.place(placements)
    learnSmallestSizes(from: results, of: placements)
    return Dictionary(
      uniqueKeysWithValues: zip(placements, results).map { placement, result in
        (placement.window, result == .placed ? .adjusted(placement.frame) : result)
      })
  }

  private func learnSmallestSizes(from results: [PlacementResult], of placements: [Placement]) {
    for (placement, result) in zip(placements, results) {
      guard let taken = result.frame(whenAskedFor: placement.frame) else { continue }
      smallestSizes.learn(from: taken, of: placement.window, askedFor: placement.frame)
    }
  }

  /// Does nothing once a later move of the window has taken over.
  private func finishMove(
    _ id: UUID, of placement: Placement, for purpose: MovePurpose, with result: PlacementResult
  ) async {
    let window = placement.window
    guard let move = movesUnderWay[window], move.id == id else { return }
    if let frame = result.frame(whenAskedFor: placement.frame) {
      endMove(of: window, at: frame)
      switch purpose {
      case .placing where move.isCorrected:
        freeFrames.endPuttingBack(window, askedFor: move.place, at: frame)
      case .placing: freeFrames.endPlacing(window, askedFor: move.place, at: frame)
      case .resizing: freeFrames.endResizing(window, askedFor: move.place, at: frame)
      case .restoring: freeFrames.forget(window)
      }
      return
    }
    var frame: ScreenRect?
    if move.hasForerunner {
      await waitUntilStill(window)
      frame = await desktop.frame(of: window)
    }
    guard movesUnderWay[window]?.id == id else { return }
    endMove(of: window, at: frame)
    if result == .gone {
      freeFrames.forget(window)
    } else {
      freeFrames.abandonPlacing(window, at: frame)
    }
  }

  private func endMove(of window: WindowID, at frame: ScreenRect?) {
    movesUnderWay[window] = nil
    endedMoves += 1
    if let frame { tellDrags(of: window, placedAt: frame) }
  }

  /// Tells the drags of a window that Zonewright moved or resized it. Those that are over count too,
  /// as long as it is still open what they did to the window.
  func tellDrags(of window: WindowID, placedAt frame: ScreenRect) {
    if drag?.window == window { drag?.hear(placedAt: frame) }
    if dragging.interruptedDrop?.window == window {
      dragging.interruptedDrop?.hear(placedAt: frame)
    }
    dragging.pendingDrops[window]?.drag.hear(placedAt: frame)
  }

  /// Whether a command is moving the window right now. Until that is done, where it is says nothing
  /// of a drag, nor of where the next command should start.
  func isUnderWay(_ window: WindowID) -> Bool {
    movesUnderWay[window] != nil
  }

  /// Waits until every move is confirmed or has failed. False when the task was cancelled first.
  func waitUntilNothingIsUnderWay() async -> Bool {
    while !movesUnderWay.isEmpty, !Task.isCancelled {
      try? await Task.sleep(for: Self.pauseBetweenLooks)
    }
    return !Task.isCancelled
  }

  /// The desktop as it will be once the windows that commands are moving have arrived.
  func plannedSnapshot() async -> DesktopSnapshot {
    var snapshot: DesktopSnapshot
    var endedBefore: Int
    repeat {
      endedBefore = endedMoves
      snapshot = await desktop.snapshot()
      // A window that arrived meanwhile may be shown where it was on its way.
    } while endedMoves != endedBefore
    return DesktopSnapshot(
      access: snapshot.access, displays: snapshot.displays,
      windows: snapshot.windows.map { window in
        guard let move = movesUnderWay[window.id] else { return window }
        return Window(id: window.id, app: window.app, frame: move.place.frame)
      })
  }

  func outcome(of result: PlacementResult, for window: WindowID) -> Outcome {
    switch result {
    case .placed: .done
    case .adjusted(let frame): .adjusted([Placement(window: window, frame: frame)])
    case .refused: .refused(.windowRefused)
    case .superseded: .nothingToDo(.superseded)
    case .gone: .nothingToDo(.windowGone)
    case .needsAccess(let app): askForAccess(to: app, of: window)
    }
  }

  /// What came of moving several windows. The first that was kept from moving counts for all, and the
  /// rest are not looked at, as only one app can be asked for at a time.
  func outcome(of results: [(window: WindowID, result: PlacementResult)]) -> Outcome {
    let remaining = results.filter { $0.result != .gone }
    if remaining.isEmpty { return .nothingToDo(.windowGone) }
    let decisive =
      remaining.first(where: \.result.keepsItsPlace)
      ?? remaining.first { $0.result == .superseded }
    if let decisive { return outcome(of: decisive.result, for: decisive.window) }
    let adjusted = remaining.compactMap { window, result in
      if case .adjusted(let frame) = result { Placement(window: window, frame: frame) } else { nil }
    }
    return adjusted.isEmpty ? .done : .adjusted(adjusted)
  }

  /// What came of moving the windows of several apps, some of which may not be controlled. All of
  /// those are asked for in one notice.
  func outcome(
    of results: [(window: WindowID, result: PlacementResult)], denied: Set<AppID>
  ) -> Outcome {
    if !denied.isEmpty { return askForAccess(toAll: denied.sorted { $0.rawValue < $1.rawValue }) }
    return results.isEmpty ? .nothingToDo(.noWindows) : outcome(of: results)
  }
}

extension PlacementResult {
  /// Whether the window is still there and did not move.
  var keepsItsPlace: Bool {
    switch self {
    case .refused, .needsAccess: true
    case .placed, .adjusted, .superseded, .gone: false
    }
  }

  /// Where the window is now, or nil when it was not placed.
  fileprivate func frame(whenAskedFor asked: ScreenRect) -> ScreenRect? {
    switch self {
    case .placed: asked
    case .adjusted(let taken): taken
    case .refused, .superseded, .gone, .needsAccess: nil
    }
  }
}
