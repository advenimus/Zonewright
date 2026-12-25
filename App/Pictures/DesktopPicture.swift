import SwiftUI
import ZoneModel

/// A display as it looks: its wallpaper with the zones of a layout over it. Give it a frame with the
/// display's shape. Each zone is a button when `pick` is given.
struct DesktopPicture<Mark: View>: View {
  let zones: [Zone]
  /// Whose wallpaper it shows. Nil for a picture of no display.
  let display: DisplayID?
  var lit: Set<ZoneID> = []
  var softlyLit: Set<ZoneID> = []
  /// See `ZoneMap`.
  var point: ((ZoneID?) -> Void)?
  var pick: ((ZoneID) -> Void)?
  /// What is on each zone, such as its number or an app's icon.
  @ViewBuilder let mark: (MapZone) -> Mark

  @Environment(\.accessibilityReduceTransparency) private var reducesTransparency
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    ZoneMap(
      zones: zones, lit: lit, softlyLit: softlyLit, point: point, pick: pick, mark: mark
    )
    .background {
      ZStack {
        WallpaperPicture(of: display)
        Rectangle().fill(reducesTransparency ? PageGrey.heavyVeil : .veil)
      }
      .accessibilityHidden(true)
    }
    .overlay {
      Rectangle()
        .strokeBorder(.primary.opacity(contrast == .increased ? 1 : 0.35), lineWidth: 1)
        .allowsHitTesting(false)
    }
    .clipped()
  }
}

extension DesktopPicture where Mark == ZoneMapNumber {
  /// Zones with their numbers.
  init(
    zones: [Zone], display: DisplayID?, lit: Set<ZoneID> = [], largestNumber: Double = 22,
    pick: ((ZoneID) -> Void)? = nil
  ) {
    self.init(zones: zones, display: display, lit: lit, pick: pick) {
      ZoneMapNumber($0, largest: largestNumber)
    }
  }
}

#Preview {
  let zones = LayoutTemplate.priority.zones()
  DesktopPicture(zones: zones, display: nil, lit: [zones[1].id], pick: { _ in })
    .frame(width: 480, height: 150)
    .padding()
}
