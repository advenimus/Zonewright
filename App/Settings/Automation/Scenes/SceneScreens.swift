import Arranging
import SwiftUI
import ZoneModel

/// The displays of a scene side by side, each with its apps where they go.
struct SceneScreens: View {
  private static let height = 84.0
  private static let spacing = 6.0
  private static let largestIcon = 24.0
  private static let mostIcons = 3

  let maps: [SceneMap]

  var body: some View {
    GeometryReader { area in
      let shapes = maps.map(\.shape).reduce(0, +)
      let gaps = Self.spacing * Double(max(maps.count - 1, 0))
      let height = min(area.size.height, shapes > 0 ? (area.size.width - gaps) / shapes : 0)
      HStack(spacing: Self.spacing) {
        ForEach(maps) { map in
          screen(map).frame(width: max(height * map.shape, 0), height: max(height, 0))
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .frame(height: Self.height)
    .accessibilityHidden(true)
  }

  private func screen(_ map: SceneMap) -> some View {
    DesktopPicture(zones: map.zones, display: map.isConnected ? map.id : nil) { zone in
      icons(map.apps[zone.zone.id] ?? [], in: zone.room)
    }
  }

  @ViewBuilder private func icons(_ apps: [AppID], in room: CGSize) -> some View {
    let shown = Array(apps.prefix(Self.mostIcons))
    let side = max(
      min(Self.largestIcon, room.height * 0.72, (room.width - 4) / Double(max(shown.count, 1))), 0)
    HStack(spacing: 1) {
      ForEach(shown, id: \.self) { app in
        AppIcon(app: app, size: side)
      }
    }
  }
}

/// Stands where the cards will be.
struct EmptyScenePicture: View {
  private static let symbols = ["envelope.fill", "globe", "terminal.fill"]

  var body: some View {
    ZStack {
      LayoutPicture(zones: LayoutTemplate.priority.zones())
      HStack(spacing: 14) {
        ForEach(Self.symbols, id: \.self) { symbol in
          Image(systemName: symbol)
            .font(.caption)
            .frame(width: 18, height: 18)
            .background(.background, in: .rect(cornerRadius: 4, style: .continuous))
        }
      }
    }
  }
}
