import ZoneModel

/// Where the person's hand is right now. It tells nothing of which keys or buttons were used, apart
/// from the modifier keys.
public struct HandState: Hashable, Sendable {
  public let pointer: ScreenPoint
  /// The modifier keys that are down.
  public let keys: ModifierKeys
  public let isButtonDown: Bool
  /// How long ago a key or a pointer button was last pressed, or the wheel turned. Modifier keys do
  /// not count.
  public let timeSinceLastPress: Duration

  public init(
    pointer: ScreenPoint, keys: ModifierKeys, isButtonDown: Bool, timeSinceLastPress: Duration
  ) {
    self.pointer = pointer
    self.keys = keys
    self.isButtonDown = isButtonDown
    self.timeSinceLastPress = timeSinceLastPress
  }
}
