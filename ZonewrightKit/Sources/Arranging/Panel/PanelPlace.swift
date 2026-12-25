import ZoneModel

/// Where the menu bar panel goes: under its icon and inside the display.
public struct PanelPlace: Hashable, Sendable {
  private static let gap = 6.0
  private static let margin = 8.0
  /// Longer than this it scrolls, on any display.
  private static let tallest = 820.0

  private let icon: ScreenRect
  private let usableArea: ScreenRect

  public init(under icon: ScreenRect, in usableArea: ScreenRect) {
    self.icon = icon
    self.usableArea = usableArea
  }

  /// In full screen the menu bar comes down over the usable area.
  private var top: Double { max(icon.y + icon.height, usableArea.y) + Self.gap }

  /// No panel here may be taller.
  public var tallest: Double {
    min(Self.tallest, usableArea.y + usableArea.height - Self.margin - top)
  }

  /// Where a panel of this size goes.
  public func frame(width: Double, height: Double) -> ScreenRect? {
    let farRight = usableArea.x + usableArea.width - Self.margin - width
    let centered = (icon.center.x - width / 2).rounded()
    return try? ScreenRect(
      x: max(min(centered, farRight), usableArea.x + Self.margin), y: top, width: width,
      height: min(height, tallest))
  }
}
