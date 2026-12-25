import AppKit
@preconcurrency import ApplicationServices
import ZoneModel

/// The part of a window that moves it when dragged.
struct TitleArea {
  /// No title bar is taller, not even one that holds a large toolbar, so further down the window's
  /// app need not be asked.
  static let tallest = 60.0
  /// Of a window without a close button to measure by.
  private static let standardHeight = 28.0
  /// What a title bar holds that does not react to a press by itself.
  private static let passiveRoles: Set = [kAXStaticTextRole, kAXToolbarRole]

  let app: AccessibilityElement
  let window: AccessibilityElement

  /// Whether a point can be in the title area, judged by the window's frame alone.
  static func mayContain(_ point: ScreenPoint, in frame: ScreenRect) -> Bool {
    frame.contains(point) && point.y < frame.y + tallest && !ResizeRim.contains(point, of: frame)
  }

  func contains(_ point: ScreenPoint) throws(AccessibilityFailure) -> Bool {
    let frame = try window.frame()
    guard point.y < frame.y + (try height(of: frame)) else { return false }
    var element = try app.element(at: point)
    while !CFEqual(element.element, window.element) {
      guard Self.passiveRoles.contains(try element.role()) else { return false }
      element = try element.element(of: kAXParentAttribute)
    }
    return true
  }

  /// The close button sits halfway down a title bar of any height.
  private func height(of frame: ScreenRect) throws(AccessibilityFailure) -> Double {
    do {
      let button = try window.element(of: kAXCloseButtonAttribute).frame()
      return 2 * (button.y - frame.y) + button.height
    } catch .unsupported {
      return Self.standardHeight
    }
  }
}
