import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// The displays a profile is for, as flat shapes in their sizes.
struct ProfilePicture: View {
  private static let width = 82.0
  private static let spacing = 3.0
  /// Points of a display to one of the picture, at most.
  private static let scale = 1.0 / 72
  /// For a display that is not connected, whose size is not known.
  private static let unknown = CGSize(width: 1920, height: 1200)

  let profile: DisplayProfile
  let displays: [Display]
  let isActive: Bool

  var body: some View {
    let sizes = sizes
    let room = Self.width - Self.spacing * Double(max(sizes.count - 1, 0))
    let scale = min(Self.scale, room / max(sizes.map(\.width).reduce(0, +), 1))
    HStack(alignment: .bottom, spacing: Self.spacing) {
      ForEach(Array(sizes.enumerated()), id: \.offset) { _, size in
        Rectangle()
          .fill(isActive ? AnyShapeStyle(Color.zoneAccent) : AnyShapeStyle(PageGrey.quietZone))
          .frame(width: size.width * scale, height: size.height * scale)
      }
    }
    .frame(width: Self.width, alignment: .leading)
    .accessibilityHidden(true)
  }

  /// Those connected from left to right, then the others. A profile for any display shows those
  /// there are now.
  private var sizes: [CGSize] {
    let connected = displays.sorted { $0.bounds.x < $1.bounds.x }
      .filter { profile.displays.isEmpty || profile.displays.contains($0.id) }
      .map { CGSize(width: $0.bounds.width, height: $0.bounds.height) }
    let others = profile.displays.subtracting(displays.map(\.id)).count
    return connected + Array(repeating: Self.unknown, count: others)
  }
}

/// Stands where the list will be.
struct EmptyProfilePicture: View {
  var body: some View {
    HStack(alignment: .bottom, spacing: 5) {
      Rectangle().fill(PageGrey.quietZone).frame(width: 78, height: 24)
      Rectangle().fill(PageGrey.quietZone).frame(width: 29, height: 20)
    }
  }
}
