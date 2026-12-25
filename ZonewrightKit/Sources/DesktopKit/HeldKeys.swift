import ZoneModel

/// The modifier keys held down from a moment on.
public struct HeldKeys: Sendable {
  public let keys: ModifierKeys
  /// When they were pressed or let go, which can be well before anyone hears of it.
  public let since: ContinuousClock.Instant

  public init(_ keys: ModifierKeys, since: ContinuousClock.Instant) {
    self.keys = keys
    self.since = since
  }
}
