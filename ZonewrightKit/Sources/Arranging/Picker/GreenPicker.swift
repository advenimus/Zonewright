import DesktopKit
import ZoneModel

/// What to offer by the green button the pointer rests on, and where.
public struct GreenPicker: Hashable, Sendable {
  public enum Choice: Hashable, Sendable {
    case zone(ZoneID)
    case part(DisplayPart)
  }

  public static let width = 232.0
  public static let padding = 10.0
  /// Between the picture of the zones and the row of halves and fill.
  public static let spacing = 8.0
  public static let rowHeight = 30.0
  private static let tallestMap = 140.0
  private static let gapBelowButton = 2.0
  /// How far the pointer may stray and still count as on the button or the picker.
  private static let slack = 6.0

  public let window: WindowID
  public let display: DisplayID
  public let zones: [Zone]
  /// Of the picture of the display, which has the display's shape.
  public let mapWidth: Double
  public let mapHeight: Double
  public let frame: ScreenRect
  let button: ScreenRect
  let windowFrame: ScreenRect

  /// Below the button, so that the pointer need not cross anything to reach it, or above where the
  /// display ends.
  init?(for window: Window, button: ScreenRect, on display: Display, zones: [Zone]) {
    let area = display.usableArea
    let widest = Self.width - 2 * Self.padding
    let shaped = (widest * area.height / area.width).rounded()
    mapHeight = min(shaped, Self.tallestMap)
    mapWidth =
      shaped > Self.tallestMap ? (Self.tallestMap * area.width / area.height).rounded() : widest
    let height = 2 * Self.padding + mapHeight + Self.spacing + Self.rowHeight
    let below = button.y + button.height + Self.gapBelowButton
    let fitsBelow = below + height <= area.y + area.height
    guard
      let frame = try? ScreenRect(
        x: min(max(button.x - Self.padding - 4, area.x), area.x + area.width - Self.width),
        y: fitsBelow ? below : button.y - Self.gapBelowButton - height,
        width: Self.width, height: height)
    else { return nil }
    self.frame = frame
    self.window = window.id
    self.display = display.id
    self.zones = zones
    self.button = button
    windowFrame = window.frame
  }

  /// Whether the pointer here is still with the picker.
  func holds(_ point: ScreenPoint) -> Bool {
    button.distance(to: point) <= Self.slack || frame.distance(to: point) <= Self.slack
  }

  func command(for choice: Choice) -> Command {
    switch choice {
    case .zone(let zone): .snap(window, [zone], display)
    case .part(let part): .snapToPart(window, part, display)
    }
  }
}

extension ScreenRect {
  /// Zero inside.
  fileprivate func distance(to point: ScreenPoint) -> Double {
    let across = max(x - point.x, 0, point.x - (x + width))
    let down = max(y - point.y, 0, point.y - (y + height))
    return max(across, down)
  }
}
