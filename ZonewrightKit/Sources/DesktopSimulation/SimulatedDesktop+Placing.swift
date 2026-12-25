import DesktopKit
import ZoneModel

extension SimulatedDesktop {
  public func beginPlacing(_ placements: [Placement]) async -> Task<[PlacementResult], Never> {
    let (begun, action) = state.withLock { state in
      defer { state.afterNextPlacement = nil }
      state.placementsAsked += placements
      return (placements.map { state.beginPlacing($0) }, state.afterNextPlacement)
    }
    let due = ContinuousClock.now + settlingTime
    return Task {
      await action?()
      var results: [PlacementResult] = []
      for placement in begun { results.append(await confirm(placement, due: due)) }
      return results
    }
  }

  private func confirm(
    _ placement: PlacementUnderWay, due: ContinuousClock.Instant
  ) async -> PlacementResult {
    while true {
      let result = state.withLock { $0.confirm(placement, isDue: .now >= due) }
      if let result { return result }
      try? await Task.sleep(for: .milliseconds(1))
    }
  }

  /// Keeps every window that is placed from now on from settling, until `letSettle`.
  public func holdSettling() {
    state.withLock { $0.isSettlingHeld = true }
  }

  public func letSettle() {
    state.withLock { $0.isSettlingHeld = false }
  }

  /// What was asked of windows through `beginPlacing`, in order.
  public var placementsAsked: [Placement] {
    state.withLock(\.placementsAsked)
  }

  /// Runs something once, when windows have been placed but have yet to count as settled.
  public func afterNextPlacement(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.afterNextPlacement = action }
  }

  public func placeHeld(_ placement: Placement) async -> PlacementResult {
    let action = state.withLock { state in
      defer { state.beforeNextHeldPlacement = nil }
      return state.beforeNextHeldPlacement
    }
    await action?()
    return state.withLock { $0.placeHeld(placement) }
  }

  /// Runs something once, while the app is taking its time to place a held window.
  public func beforeNextHeldPlacement(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.beforeNextHeldPlacement = action }
  }

  /// What was asked of windows while they were held, in order.
  public var heldPlacements: [Placement] {
    state.withLock(\.heldPlacements)
  }
}

extension SimulatedDesktop.State {
  mutating func beginPlacing(_ placement: Placement) -> PlacementUnderWay {
    let displays = displays
    let start = windows.first { $0.id == placement.window }
    let number = takeOver(placement.window)
    let result = take(placement) { taken in
      guard let display = displays.display(holding: placement.frame), taken != placement.frame
      else { return taken }
      return taken.moved(inside: display.usableArea, margin: placement.margin)
    }
    if let start {
      if !result.isTaken {
        leaveToLand(start)
      } else if start.quirk == .movesLate {
        keepOnTheWay(from: start.frame, placement.window)
      }
    }
    return PlacementUnderWay(window: placement.window, number: number, result: result)
  }

  /// The window has its new size but is still in its old place.
  fileprivate mutating func keepOnTheWay(from start: ScreenRect, _ window: WindowID) {
    guard let index = windows.firstIndex(where: { $0.id == window }) else { return }
    let landing = windows[index].frame
    landings[window] = Landing(frame: landing)
    windows[index].frame = landing.with(x: start.x, y: start.y)
  }

  /// A placement that fails does not stop the window from finishing an earlier one.
  private mutating func leaveToLand(_ window: SimulatedWindow) {
    guard landings[window.id] != nil else { return }
    landings[window.id]?.readsLeft = window.lateness
  }

  mutating func land(_ window: WindowID) {
    guard let landing = landings.removeValue(forKey: window),
      let index = windows.firstIndex(where: { $0.id == window })
    else { return }
    windows[index].frame = landing.frame
  }

  /// Returns what tells the new placement from the ones it takes over from.
  @discardableResult
  mutating func takeOver(_ window: WindowID) -> Int {
    let number = placementNumbers[window, default: 0] + 1
    placementNumbers[window] = number
    return number
  }

  /// Nil while the window has yet to settle.
  mutating func confirm(
    _ placement: PlacementUnderWay, isDue: Bool
  ) -> PlacementResult? {
    guard placementNumbers[placement.window] == placement.number else { return .superseded }
    guard isDue, !isSettlingHeld else { return nil }
    if placement.result.isTaken { land(placement.window) }
    return placement.result
  }

  mutating func placeHeld(_ placement: Placement) -> PlacementResult {
    heldPlacements.append(placement)
    takeOver(placement.window)
    return take(placement) { $0 }
  }

  /// The window takes the frame it is asked for, as far as it will, and then where `resting` says.
  mutating func take(
    _ placement: Placement, resting: (ScreenRect) -> ScreenRect
  ) -> PlacementResult {
    guard let index = windows.firstIndex(where: { $0.id == placement.window }) else {
      return .gone
    }
    guard access.covers(windows[index].app) else { return .needsAccess(windows[index].app) }
    if windows[index].quirk == .refuses { return .refused }
    if windows[index].quirk == .closesWhenPlaced {
      windows.remove(at: index)
      return .gone
    }
    landings[placement.window] = nil
    let taken = resting(windows[index].frame(whenAskedFor: placement.frame))
    // A window that has yet to finish a move of its own puts itself back afterwards.
    if windows[index].comingFrames.isEmpty { windows[index].frame = taken }
    if press?.window == placement.window { press?.carryOn(from: windows[index].frame) }
    return taken == placement.frame ? .placed : .adjusted(taken)
  }
}

extension PlacementResult {
  fileprivate var isTaken: Bool {
    switch self {
    case .placed, .adjusted: true
    case .refused, .superseded, .needsAccess, .gone: false
    }
  }
}
