import Arranging
import Observation
import SwiftUI
import ZoneModel

/// What the overlay of one display draws, measured from its top-left corner.
@MainActor
@Observable
final class OverlayPicture {
  struct NumberedZone: Identifiable, Equatable {
    let id: ZoneID
    let number: Int
    let frame: CGRect
  }

  private(set) var zones: [NumberedZone] = []
  private(set) var targets: Set<ZoneID> = []
  /// Where the window would land, which may stretch over several zones.
  private(set) var targetFrame: CGRect?
  /// False when a window snaps at an edge, where only the target shows.
  private(set) var showsZones = true

  init() {}

  /// A picture that stays as it is, of zones with ids of their own, so that what is drawn on them
  /// keeps its place from one picture to the next and can move.
  init(zones: [NumberedZone], targets: Set<ZoneID>, targetFrame: CGRect?) {
    self.zones = zones
    self.targets = targets
    self.targetFrame = targetFrame
  }

  /// A picture that stays as it is. `target` counts from 0.
  init(zones frames: [CGRect], target: Int, targetFrame: CGRect) {
    zones = frames.enumerated().map { NumberedZone(id: ZoneID(), number: $0 + 1, frame: $1) }
    targets = [zones[target].id]
    self.targetFrame = targetFrame
  }

  /// Observers hear only of real changes, so a new target does not redraw the zones.
  func update(from overlay: ZoneOverlay) {
    zones = overlay.zones.enumerated().map { index, zone in
      NumberedZone(id: zone.id, number: index + 1, frame: CGRect(zone.frame, in: overlay.area))
    }
    showsZones = overlay.showsZones
    targets = overlay.targets
    targetFrame = overlay.targetFrame.map { CGRect($0, in: overlay.area) }
  }

  func clearTarget() {
    targets = []
    targetFrame = nil
  }
}

extension CGRect {
  fileprivate init(_ rect: ScreenRect, in area: ScreenRect) {
    self.init(x: rect.x - area.x, y: rect.y - area.y, width: rect.width, height: rect.height)
  }
}
