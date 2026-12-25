/// Whether holding the snap key on its own shows the zones, and how long it takes.
public struct HoldPreview: Hashable, Sendable {
  public static let delayRange = 0.2...1.5

  public var isOn: Bool
  /// In seconds, always within `delayRange`.
  public var delay: Double { didSet { delay = delay.limited(to: Self.delayRange) } }

  public init(isOn: Bool = false, delay: Double = 0.5) {
    self.isOn = isOn
    self.delay = delay.limited(to: Self.delayRange)
  }
}
