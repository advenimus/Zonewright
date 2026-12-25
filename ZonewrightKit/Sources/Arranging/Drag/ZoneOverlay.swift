import DesktopKit
import ZoneModel

/// The zones of one display while a window is dragged. They touch, whatever the gap and margin.
public struct ZoneOverlay: Identifiable, Hashable, Sendable {
  public struct ZoneFrame: Identifiable, Hashable, Sendable {
    public let id: ZoneID
    public let frame: ScreenRect
  }

  public let display: DisplayID
  /// The display's usable area, which the overlay covers.
  public let area: ScreenRect
  /// In the order of their numbers, starting at 1.
  public let zones: [ZoneFrame]
  /// The zones the window would cover if it were let go now. Empty when it would not snap here.
  public internal(set) var targets: Set<ZoneID> = []
  /// The rectangle the window would fill if it were let go now, with the gap and margin it keeps.
  public internal(set) var targetFrame: ScreenRect?
  /// False while a window is dragged without the snap key, so that the overlay can be made ready.
  public internal(set) var isShown = false
  /// False at an edge of the display, where only the target shows.
  public internal(set) var showsZones = true

  public var id: DisplayID { display }

  /// False in full screen, where the overlay never shows.
  let hasLayout: Bool

  init(display: Display, layout: Layout?) {
    self.display = display.id
    area = display.usableArea
    hasLayout = layout != nil
    zones = (layout?.zones ?? []).map {
      ZoneFrame(id: $0.id, frame: $0.frame(in: display.usableArea))
    }
  }
}

/// Where a dragged window would land. Displays can share a layout, so zones alone do not name it.
struct ZoneTarget: Equatable {
  let display: DisplayID
  var zones: Set<ZoneID>
}

extension [ZoneOverlay] {
  /// The one of the display where the window would land if it were let go now.
  private var targeted: ZoneOverlay? { first { $0.targetFrame != nil } }

  /// Whether the window would land, and in another place than `others` say.
  func hasNewTarget(since others: [ZoneOverlay]) -> Bool {
    guard let targeted else { return false }
    let other = others.targeted
    return targeted.display != other?.display || targeted.targets != other?.targets
      || targeted.targetFrame != other?.targetFrame
  }
}
