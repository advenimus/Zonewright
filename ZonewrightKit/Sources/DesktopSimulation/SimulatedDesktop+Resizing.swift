import DesktopKit
import ZoneModel

/// Windows resized at a divider.
extension SimulatedDesktop {
  public func resizeHeld(
    _ placement: Placement, keeping edge: ScreenEdge
  ) async -> PlacementResult {
    let app = state.withLock { state in
      let app = state.windows.first { $0.id == placement.window }?.app
      state.resizes.append(placement)
      state.resizesUnderWay[app, default: 0] += 1
      state.mostResizesAtOnce = max(state.mostResizesAtOnce, state.resizesUnderWay[app] ?? 0)
      return app
    }
    await waitWhileHeldUp(app)
    return state.withLock { state in
      state.resizesUnderWay[app, default: 0] -= 1
      return state.resizeHeld(placement, keeping: edge)
    }
  }

  func waitWhileHeldUp(_ app: AppID?) async {
    while let app, state.withLock({ $0.appsHeldUp.contains(app) }) {
      try? await Task.sleep(for: .milliseconds(1))
    }
  }

  /// Keeps an app from answering when its windows are resized at a divider, grabbed or given focus,
  /// until `letGoOn`.
  public func holdUp(_ app: AppID) {
    state.withLock { _ = $0.appsHeldUp.insert(app) }
  }

  public func letGoOn(_ app: AppID) {
    state.withLock { _ = $0.appsHeldUp.remove(app) }
  }

  /// The most resizes that one app had to deal with at the same time.
  public var mostResizesAtOnce: Int {
    state.withLock(\.mostResizesAtOnce)
  }

  /// Where all windows were after each resize at a divider.
  public var framesAfterResizes: [[WindowID: ScreenRect]] {
    state.withLock(\.framesAfterResizes)
  }

  /// What was asked of windows at a divider, in order.
  public var resizes: [Placement] {
    state.withLock(\.resizes)
  }
}

extension SimulatedDesktop.State {
  mutating func resizeHeld(_ placement: Placement, keeping edge: ScreenEdge) -> PlacementResult {
    defer {
      framesAfterResizes.append(
        Dictionary(uniqueKeysWithValues: windows.map { ($0.id, $0.frame) }))
    }
    takeOver(placement.window)
    if let index = windows.firstIndex(where: { $0.id == placement.window }),
      let answer = windows[index].resizeLate(to: placement.frame)
    {
      return answer
    }
    return take(placement) { $0.moved(to: edge, of: placement.frame) }
  }
}
