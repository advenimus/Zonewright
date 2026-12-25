import AppKit
import ZoneModel

// The only place AppKit's upward y axis is turned into the downward one of `ScreenRect`, and back.
// AppKit's origin is the bottom-left corner of the primary screen, which is the first one listed.

extension ScreenRect {
  /// Nil when there is no screen or the rectangle is empty.
  @MainActor
  public init?(appKit rect: NSRect) {
    guard let primary = NSScreen.screens.first else { return nil }
    try? self.init(
      x: rect.minX, y: primary.frame.height - rect.maxY, width: rect.width, height: rect.height)
  }
}

extension NSRect {
  /// Where AppKit puts a window that should cover a rectangle, or nil when there is no screen.
  @MainActor
  public init?(_ rect: ScreenRect) {
    guard let primary = NSScreen.screens.first else { return nil }
    self.init(
      x: rect.x, y: primary.frame.height - rect.y - rect.height, width: rect.width,
      height: rect.height)
  }
}

extension NSPoint {
  /// Nil when there is no screen.
  @MainActor
  public init?(_ point: ScreenPoint) {
    guard let primary = NSScreen.screens.first else { return nil }
    self.init(x: point.x, y: primary.frame.height - point.y)
  }
}
