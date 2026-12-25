import Arranging
import SwiftUI
import ZoneModel

/// Zones as they look now: accent, numbers and highlight. The highlight goes to the next zone and
/// back when "Animate snaps" is changed, to show what that does.
struct LookPicture: View {
  private static let zones = LayoutTemplate.priority.zones()

  let arranger: Arranger

  @State private var target = 0
  @State private var replay = 0

  var body: some View {
    GeometryReader { area in
      let frames = Self.zones.map { $0.frame(in: area.size) }
      ZStack(alignment: .topLeading) {
        DrawnWallpaper()
        ZoneOverlayView(
          picture: OverlayPicture(
            zones: zip(Self.zones, frames).enumerated().map { index, pair in
              OverlayPicture.NumberedZone(id: pair.0.id, number: index + 1, frame: pair.1)
            },
            targets: [Self.zones[target].id], targetFrame: frames[target]),
          arranger: arranger, largestBadge: 32)
      }
      .clipped()
    }
    .accessibilityHidden(true)
    .onChange(of: AppLook.shared.settings.animatesSnaps) { replay += 1 }
    .task(id: replay) {
      guard replay > 0 else { return }
      target = 1
      try? await Task.sleep(for: .seconds(0.9))
      target = 0
    }
  }
}
