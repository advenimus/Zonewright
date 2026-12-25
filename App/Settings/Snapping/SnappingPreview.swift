import Arranging
import SwiftUI
import ZoneModel

/// A small desktop with a window on its way to the middle zone, drawn as the overlay draws it.
struct SnappingPreview: View {
  /// The usable area of the display it stands for, in points.
  private static let desktop = CGSize(width: 1280, height: 400)
  private static let scale = 0.32

  let arranger: Arranger
  var layout = Layout.threeColumns
  /// The zone the window is on its way to, counted from 0.
  var target = 1
  var alwaysShowsNumbers = false

  var body: some View {
    PreviewDesktop(
      size: CGSize(
        width: Self.desktop.width * Self.scale, height: Self.desktop.height * Self.scale)
    ) {
      ForEach(frames, id: \.self) { PreviewWindow(frame: $0) }
      ZoneOverlayView(
        picture: OverlayPicture(
          zones: layout.zones.map { frame(of: $0, spacing: Spacing()) }, target: target,
          targetFrame: frames[target]),
        arranger: arranger, largestBadge: 24, alwaysShowsNumbers: alwaysShowsNumbers)
    }
  }

  private var frames: [CGRect] {
    layout.zones.map { frame(of: $0, spacing: arranger.snapSettings.spacing) }
  }

  private func frame(of zone: Zone, spacing: Spacing) -> CGRect {
    guard
      let area = try? ScreenRect(
        x: 0, y: 0, width: Self.desktop.width, height: Self.desktop.height)
    else { return .zero }
    let frame = SpacedArea(area, spacing: spacing).frame(of: zone)
    return CGRect(
      x: frame.x * Self.scale, y: frame.y * Self.scale, width: frame.width * Self.scale,
      height: frame.height * Self.scale)
  }
}
