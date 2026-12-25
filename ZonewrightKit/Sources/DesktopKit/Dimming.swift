/// Every display darkened behind one window, which stays bright along with all that is in front.
public struct Dimming: Hashable, Sendable {
  public let window: WindowID
  /// From 0, which changes nothing, to 1, which is black.
  public let strength: Double

  public init(window: WindowID, strength: Double) {
    self.window = window
    self.strength = strength
  }
}
