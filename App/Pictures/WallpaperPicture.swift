import DesktopKit
import SwiftUI
import ZoneModel

/// The wallpaper of a display, filling the picture. A drawn one takes its place when there is no
/// display, or when its own cannot be read, as with a film.
struct WallpaperPicture: View {
  /// Wallpapers have about this shape, width over height. One that fills a narrower picture is as
  /// high as that, and so longer than it is wide.
  private nonisolated static let usualShape = 1.78

  private struct Request: Hashable {
    let key: WallpaperShelf.Key
    let pixels: Double
    let round: Int
  }

  let display: DisplayID?
  private let wallpapers = Wallpapers.shared
  /// How long the wallpaper is in this picture. Nil before its first layout.
  @State private var length: Double?
  @Environment(\.colorScheme) private var scheme
  @Environment(\.displayScale) private var displayScale

  init(of display: DisplayID?) {
    self.display = display
  }

  var body: some View {
    if let display {
      let key = WallpaperShelf.Key(display: display, isDark: scheme == .dark)
      let request = length.map {
        Request(key: key, pixels: $0 * displayScale, round: wallpapers.round)
      }
      Rectangle()
        .fill(PageGrey.quietZone)
        .overlay {
          switch wallpapers.shelf.picture(for: key) {
          case .some(.some(let picture)):
            Image(decorative: picture, scale: 1).resizable().scaledToFill()
          case .some(.none): DrawnWallpaper()
          case .none: EmptyView()
          }
        }
        .clipped()
        // A picture that fills can be larger than its frame, and takes clicks there.
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onGeometryChange(for: Double.self) {
          max($0.size.width, $0.size.height * Self.usualShape)
        } action: {
          length = $0
        }
        .task(id: request) {
          if let request { await wallpapers.shelf.load(request.key, pixels: request.pixels) }
        }
    } else {
      DrawnWallpaper()
    }
  }
}
