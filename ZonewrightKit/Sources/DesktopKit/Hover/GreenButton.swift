import ZoneModel

/// The green button of a window, which makes it full screen or larger.
public struct GreenButton: Hashable, Sendable {
  public let window: WindowID
  public let frame: ScreenRect

  public init(window: WindowID, frame: ScreenRect) {
    self.window = window
    self.frame = frame
  }
}
