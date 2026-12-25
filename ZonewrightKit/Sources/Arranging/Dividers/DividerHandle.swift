import ZoneModel

/// The part of a divider the person can take hold of right now.
public struct DividerHandle: Hashable, Sendable {
  /// Wide enough to hit, and hardly wider than the rims that resize the windows beside it.
  static let thickness = 10.0

  public let axis: DividerAxis
  public let frame: ScreenRect
  public let isDragged: Bool
}
