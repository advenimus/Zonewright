import DesktopKit
import ZoneModel

/// What lies under the dimming: the windows that were behind when it was put there, until each is
/// brought to the front.
struct SimulatedDim {
  let strength: Double
  var behind: Set<WindowID>
}

extension SimulatedDesktop {
  public func windowInUse() async -> WindowID? {
    state.withLock(\.focusedWindow)
  }

  /// Leaves no window focused, as a click on the desktop does.
  public func focusNothing() {
    state.withLock { $0.focusedWindow = nil }
  }

  @discardableResult
  public func dim(_ dimming: Dimming?) async -> Bool {
    let delay = state.withLock { state in
      defer { state.beforeNextDim = nil }
      state.dimsAsked += 1
      return state.beforeNextDim
    }
    await delay?()
    return state.withLock { state in
      guard let dimming,
        let index = state.windows.firstIndex(where: { $0.id == dimming.window && $0.isOnScreen })
      else {
        state.dim = nil
        return false
      }
      let behind = state.windows[(index + 1)...].map(\.id)
      state.dim = SimulatedDim(strength: dimming.strength, behind: Set(behind))
      return true
    }
  }

  /// Runs something once before the next dimming takes effect, as a slow window server would.
  public func beforeNextDim(_ action: @escaping @Sendable () async -> Void) {
    state.withLock { $0.beforeNextDim = action }
  }

  /// How often it was asked to dim, or to stop dimming.
  public var dimsAsked: Int {
    state.withLock(\.dimsAsked)
  }

  /// The windows on screen that are darkened.
  public var dimmedWindows: Set<WindowID> {
    state.withLock { state in
      Set(state.windows.filter(\.isOnScreen).map(\.id)).intersection(state.dim?.behind ?? [])
    }
  }

  /// How dark, or nil when nothing is darkened.
  public var dimStrength: Double? {
    state.withLock { $0.dim?.strength }
  }
}
