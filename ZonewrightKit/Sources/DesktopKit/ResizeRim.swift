import ZoneModel

/// The rim of a window that resizes it when dragged. macOS lets it follow the window's rounded
/// corners, so there it reaches much further in than along the sides.
package enum ResizeRim {
  package static let width = 4.0
  /// Of the rim's inner edge, as macOS 27.3 draws it for a window with a title bar.
  private static let cornerRadius = 22.0

  /// Whether a point inside the frame is on the rim.
  package static func contains(_ point: ScreenPoint, of frame: ScreenRect) -> Bool {
    let across = distanceFromSides(point.x - frame.x, length: frame.width)
    let down = distanceFromSides(point.y - frame.y, length: frame.height)
    if min(across, down) < 0 { return true }
    let corner = ScreenPoint(x: cornerRadius, y: cornerRadius)
    let isInCorner = max(across, down) < cornerRadius
    return isInCorner && ScreenPoint(x: across, y: down).distance(to: corner) > cornerRadius
  }

  /// From the inner edge of the rim on the nearer side, and negative on the rim itself.
  private static func distanceFromSides(_ offset: Double, length: Double) -> Double {
    min(offset, length - offset) - width
  }
}
