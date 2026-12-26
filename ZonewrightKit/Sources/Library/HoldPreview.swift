/// Whether holding the snap key on its own shows the zones, and how long it takes.
public struct HoldPreview: Hashable, Sendable {
  public static let defaultDelay = 0.5
  public static let delayRange = 0.2...1.5

  public var isOn: Bool
  /// In seconds, always within `delayRange`.
  public var delay: Double {
    didSet { delay = delay.limited(to: Self.delayRange, fallback: Self.defaultDelay) }
  }

  public init(isOn: Bool = false, delay: Double = Self.defaultDelay) {
    self.isOn = isOn
    self.delay = delay.limited(to: Self.delayRange, fallback: Self.defaultDelay)
  }
}
