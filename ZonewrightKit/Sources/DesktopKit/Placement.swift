import ZoneModel

/// A window and the rectangle it should fill.
public struct Placement: Hashable, Sendable {
  public let window: WindowID
  public let frame: ScreenRect
  /// The room a window that takes another size leaves along the edges of the usable area, if it fits.
  public let margin: Double

  public init(window: WindowID, frame: ScreenRect, margin: Double = 0) {
    self.window = window
    self.frame = frame
    self.margin = margin
  }
}

public enum PlacementResult: Hashable, Sendable {
  case placed
  /// The window took a different rectangle from the one asked for.
  case adjusted(ScreenRect)
  case refused
  /// The window was given another frame before it was confirmed in this one.
  case superseded
  /// Nil for an app without a bundle identifier, which needs access to all apps.
  case needsAccess(AppID?)
  case gone
}
