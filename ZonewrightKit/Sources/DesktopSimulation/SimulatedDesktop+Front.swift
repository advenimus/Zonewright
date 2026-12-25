extension SimulatedDesktop {
  /// Brings Zonewright itself to the front, as opening one of its links does. The window the person
  /// was using loses focus until the front is handed back or a window is clicked.
  public func activateOwnApp() {
    state.withLock { $0.isOwnAppInFront = true }
  }

  /// Keeps whoever hands the front back from returning, until `letHandBack`, as a Mac does while the
  /// other app comes forward. Anyone who asks meanwhile finds another app in front already.
  public func holdHandBack() {
    state.withLock { $0.isHandBackHeld = true }
  }

  public func letHandBack() {
    state.withLock { $0.isHandBackHeld = false }
  }

  public func handBackFront() async {
    let wasInFront = state.withLock { state in
      defer { state.isOwnAppInFront = false }
      return state.isOwnAppInFront
    }
    while wasInFront, state.withLock(\.isHandBackHeld) {
      try? await Task.sleep(for: .milliseconds(1))
    }
  }
}
