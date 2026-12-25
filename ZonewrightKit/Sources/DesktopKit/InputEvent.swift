import ZoneModel

/// What a person does with the main pointer button, and the keys held meanwhile.
public enum InputEvent: Hashable, Sendable {
  case pointerDown(at: ScreenPoint, holding: ModifierKeys)
  /// The pointer moved, or the held keys changed, while the button is down.
  case pointerDragged(to: ScreenPoint, holding: ModifierKeys)
  /// macOS can lose this, as when the screen locks, and then goes on telling of keys as if the button
  /// were down. `Desktop.handState` knows better.
  case pointerUp(at: ScreenPoint, holding: ModifierKeys)
  /// The person pressed Escape while the button is down and `InputEvents` listened for it.
  case dragCancelled
  /// The person drags a window by any part, as `InputEvents.grabWindows` lets them. Its app was not
  /// told, so the window stays where it is until Zonewright moves it. The moves and the release
  /// follow as for any press.
  case windowGrabbed(WindowID, at: ScreenPoint, holding: ModifierKeys)
}

public struct ModifierKeys: OptionSet, Hashable, Sendable {
  public let rawValue: Int

  public init(rawValue: Int) {
    self.rawValue = rawValue
  }

  public static let shift = ModifierKeys(rawValue: 1 << 0)
  public static let control = ModifierKeys(rawValue: 1 << 1)
  public static let option = ModifierKeys(rawValue: 1 << 2)
  public static let command = ModifierKeys(rawValue: 1 << 3)
  public static let function = ModifierKeys(rawValue: 1 << 4)
}
