import DesktopKit

extension SimulatedDesktop {
  /// Turns exactly these switches on, as the person does in System Settings.
  public func setTiling(_ switches: Set<TilingSwitch>) {
    state.withLock { $0.tilingSwitchesOn = switches }
  }

  /// Keeps the switches as they are whatever Zonewright does, as a managed Mac can.
  public func lockTiling() {
    state.withLock { $0.isTilingLocked = true }
  }

  public func tilingSwitchesOn() async -> Set<TilingSwitch> {
    state.withLock(\.tilingSwitchesOn)
  }

  public func turnOffTiling(_ switches: Set<TilingSwitch>) async {
    state.withLock { if !$0.isTilingLocked { $0.tilingSwitchesOn.subtract(switches) } }
  }
}
