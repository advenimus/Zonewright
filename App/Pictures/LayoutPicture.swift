import SwiftUI
import ZoneModel

/// Which zones of a picture are in the accent colour.
enum LitZones: Equatable {
  case none
  case all
  case only(Set<ZoneID>)

  func contains(_ zone: ZoneID) -> Bool {
    switch self {
    case .none: false
    case .all: true
    case .only(let zones): zones.contains(zone)
    }
  }
}

/// A layout in small: flat, square zones with a hairline between them. Grey, with the lit zones in the
/// accent colour.
struct LayoutPicture: View {
  private static let line = 1.0

  let zones: [Zone]
  var lit = LitZones.none

  var body: some View {
    let accent = Color.zoneAccent
    Canvas { context, size in
      if zones.isEmpty {
        let edge = CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5)
        context.stroke(Path(edge), with: .style(PageGrey.quietZone))
      }
      // The smallest is on top, as it is for a dragged window.
      for zone in zones.largestFirst {
        let frame = Self.pointAligned(zone.frame(in: size))
        // Cuts the zone and the line around it out of those below. The greys are see-through, and
        // would add up.
        context.blendMode = .clear
        context.fill(Path(Self.withLine(frame)), with: .color(.black))
        context.blendMode = .normal
        context.fill(
          Path(Self.leavingLine(frame)),
          with: lit.contains(zone.id) ? .color(accent) : .style(PageGrey.quietZone))
      }
    }
    .accessibilityHidden(true)
  }

  /// Zones that meet have an edge in common, which stays one when it is rounded.
  private static func pointAligned(_ frame: CGRect) -> CGRect {
    let (left, top) = (frame.minX.rounded(), frame.minY.rounded())
    return CGRect(
      x: left, y: top, width: max(frame.maxX.rounded() - left, 1),
      height: max(frame.maxY.rounded() - top, 1))
  }

  private static func withLine(_ frame: CGRect) -> CGRect {
    CGRect(
      x: frame.minX, y: frame.minY, width: frame.width + line, height: frame.height + line)
  }

  /// The line to the left of the zone and above it, unless it begins at the edge. The others are
  /// outside it, where a zone that meets it has its own.
  private static func leavingLine(_ frame: CGRect) -> CGRect {
    let left = frame.minX > 0 ? line : 0
    let top = frame.minY > 0 ? line : 0
    return CGRect(
      x: frame.minX + left, y: frame.minY + top, width: max(frame.width - left, line),
      height: max(frame.height - top, line))
  }
}

extension [Zone] {
  fileprivate var largestFirst: [Zone] {
    sorted { $0.bounds.width * $0.bounds.height > $1.bounds.width * $1.bounds.height }
  }
}

#Preview {
  VStack {
    LayoutPicture(zones: LayoutTemplate.priority.zones())
    LayoutPicture(zones: LayoutTemplate.centered.zones(), lit: .all)
  }
  .frame(width: 240, height: 140)
  .padding()
}
