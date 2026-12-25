import SwiftUI
import ZoneModel

/// A desktop with three zones and a window in the middle one.
struct SnappedWindowPicture: View {
  private let zones = Layout.threeColumns.zones

  var body: some View {
    DesktopPicture(zones: zones, display: nil) { zone in
      if zone.number == 2 {
        PreviewWindow(
          frame: CGRect(
            x: 0, y: 0, width: zone.room.width - 6, height: zone.room.height - 6))
      }
    }
  }
}
