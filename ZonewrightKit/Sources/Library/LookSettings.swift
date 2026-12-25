/// How Zonewright itself looks and shows up. Kept on this Mac.
public struct LookSettings: Equatable, Sendable {
  public var showsDockIcon = false
  public var appearance = Appearance.system
  public var accent = AccentChoice.system
  public var showsZoneNumbers = true
  public var animatesSnaps = true

  public init() {}

  public func animates(reducingMotion: Bool) -> Bool {
    animatesSnaps && !reducingMotion
  }
}

public enum Appearance: String, CaseIterable, Sendable {
  case system, light, dark
}
