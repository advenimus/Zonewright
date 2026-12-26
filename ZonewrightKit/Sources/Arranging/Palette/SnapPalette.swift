import DesktopKit
import Foundation
import ZoneModel

/// Something the snap palette can place its window into.
public enum PaletteChoice: Hashable, Sendable {
  /// Counted from 1, as zones are numbered.
  case zone(Int)
  case part(DisplayPart)
}

/// The snap palette while it is open: the layout of one display, for the window that was focused.
public struct SnapPalette: Hashable, Sendable {
  /// The parts it offers besides the zones, in the order it shows them.
  public static let parts: [DisplayPart] = [
    .half(.left), .half(.right), .half(.top), .half(.bottom), .fill,
  ]

  /// Tells one opening from the next.
  public let id = UUID()
  public let window: WindowID
  public let display: DisplayID
  public let layoutName: String
  /// Where it was asked for: at the pointer.
  let anchor: ScreenPoint
  /// Without gap or margin, as zones are drawn.
  let zonedArea: ZonedArea

  /// What Return would choose.
  public internal(set) var highlight: PaletteChoice
  /// The zone to go back to from the parts, counted from 1.
  private var lastZone = 1

  init(
    window: WindowID, display: DisplayID, layout: ZoneModel.Layout, usableArea: ScreenRect,
    anchor: ScreenPoint
  ) {
    self.window = window
    self.display = display
    layoutName = layout.name
    self.anchor = anchor
    zonedArea = ZonedArea(zones: layout.zones, usableArea: usableArea)
    highlight = layout.zones.isEmpty ? .part(Self.parts[0]) : .zone(1)
  }

  public var usableArea: ScreenRect { zonedArea.usableArea }

  /// In the order of their numbers, where they are in `usableArea`.
  public var zoneFrames: [ScreenRect] {
    zonedArea.zones.map { $0.frame(in: usableArea) }
  }

  /// Where a panel of this size goes: around the pointer, and inside the display.
  public func panelFrame(width: Double, height: Double) -> ScreenRect? {
    let around = try? ScreenRect(
      x: (anchor.x - width / 2).rounded(), y: (anchor.y - height / 2).rounded(), width: width,
      height: height)
    return around?.moved(inside: usableArea)
  }

  /// The command that makes a choice, or nil for a zone the layout does not have.
  func command(for choice: PaletteChoice) -> Command? {
    switch choice {
    case .zone(let number):
      guard number >= 1, number <= zonedArea.zones.count else { return nil }
      return .snap(window, [zonedArea.zones[number - 1].id], display)
    case .part(let part):
      return .snapToPart(window, part, display)
    }
  }

  /// Zones lie as on the display, and the parts make a row below them.
  mutating func moveHighlight(_ direction: Direction) {
    switch highlight {
    case .zone(let number):
      if let next = zonedArea.index(nextTo: number - 1, direction) {
        highlight = .zone(next + 1)
      } else if direction == .down {
        lastZone = number
        highlight = .part(Self.parts[0])
      }
    case .part(let part):
      let place = Self.parts.firstIndex(of: part) ?? 0
      switch direction {
      case .left: highlight = .part(Self.parts[max(place - 1, 0)])
      case .right: highlight = .part(Self.parts[min(place + 1, Self.parts.count - 1)])
      case .up where !zonedArea.zones.isEmpty: highlight = .zone(lastZone)
      case .up, .down: break
      }
    }
  }
}
