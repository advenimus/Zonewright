/// Whether everything but the focused window is dimmed, and how much.
public struct FocusMode: Hashable, Sendable {
  public static let strengthRange = 0.15...0.85

  public var isOn: Bool
  /// How much of what is behind is darkened, always within `strengthRange`.
  public var strength: Double { didSet { strength = strength.limited(to: Self.strengthRange) } }

  public init(isOn: Bool = false, strength: Double = 0.45) {
    self.isOn = isOn
    self.strength = strength.limited(to: Self.strengthRange)
  }
}
