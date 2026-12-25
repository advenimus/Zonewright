import DesktopKit
import Foundation
import ZoneModel

/// What a person does with the keyboard, and what can be told of their hand without knowing it.
extension SimulatedDesktop {
  /// Holds these modifier keys and no others. An earlier `since` is a press that is heard late.
  public func holdKeys(_ keys: ModifierKeys, since: ContinuousClock.Instant = .now) {
    let readers = state.withLock { state -> [AsyncStream<HeldKeys>.Continuation] in
      guard keys != state.heldKeys else { return [] }
      state.heldKeys = keys
      return Array(state.keyReaders.values)
    }
    let held = HeldKeys(keys, since: since)
    for reader in readers { reader.yield(held) }
  }

  /// Presses any other key, clicks another button or turns the wheel. Nobody hears which.
  public func typeKey() {
    state.withLock { $0.lastPress = .now }
  }

  public var modifierKeyChanges: AsyncStream<HeldKeys> {
    AsyncStream { continuation in
      let reader = UUID()
      state.withLock { $0.keyReaders[reader] = continuation }
      continuation.onTermination = { [weak self] _ in
        self?.state.withLock { $0.keyReaders[reader] = nil }
      }
    }
  }

  /// How many readers of `modifierKeyChanges` there are.
  public var keyReaders: Int {
    state.withLock(\.keyReaders.count)
  }

  public func handState() async -> HandState? {
    state.withLock { state in
      guard let pointer = state.pointer else { return nil }
      return HandState(
        pointer: pointer, keys: state.heldKeys, isButtonDown: state.isButtonDown,
        timeSinceLastPress: state.lastPress.map { .now - $0 } ?? .seconds(3600))
    }
  }
}
