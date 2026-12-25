import Arranging
import SwiftUI

/// Frosted zones set apart by hairlines, with one pane of glass that glides to the target.
struct ZoneOverlayView: View {
  let picture: OverlayPicture
  let arranger: Arranger
  /// Of the circle around a zone's number. It is smaller in a small zone.
  var largestBadge = 52.0
  /// For a picture that is about the numbers, also when they are turned off.
  var alwaysShowsNumbers = false

  var body: some View {
    let opacity = arranger.snapSettings.highlightOpacity
    ZStack(alignment: .topLeading) {
      if picture.showsZones {
        Rectangle().fill(.ultraThinMaterial).opacity(opacity)
        ZoneOutlines(zones: picture.zones.map(\.frame))
      }
      TargetPane(picture: picture, opacity: opacity)
      if picture.showsZones && (alwaysShowsNumbers || AppLook.shared.settings.showsZoneNumbers) {
        ForEach(picture.zones) { zone in
          ZoneBadge(zone: zone, picture: picture, largestSize: largestBadge)
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .ignoresSafeArea()
    .accessibilityHidden(true)
  }
}

private struct TargetPane: View {
  let picture: OverlayPicture
  let opacity: Double
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    // It appears in place and glides only from one target to the next.
    if let frame = picture.targetFrame {
      Color.clear
        // Painted, because glass drops its own tint while its app is inactive, as Zonewright is.
        .background(Color.zoneAccent.opacity(0.42))
        .glassEffect(.regular, in: .rect)
        .opacity(opacity)
        .overlay { Rectangle().strokeBorder(.white.opacity(0.65), lineWidth: 1) }
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
        .animation(glide, value: frame)
    }
  }

  private var glide: Animation? { .glide(reducingMotion: reduceMotion) }
}

private struct ZoneBadge: View {
  private static let distanceFromBottom = 22.0

  let zone: OverlayPicture.NumberedZone
  let picture: OverlayPicture
  let largestSize: Double
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    let isTarget = picture.targets.contains(zone.id)
    let size = min(largestSize, min(zone.frame.width, zone.frame.height) / 2)
    Text(zone.number, format: .number)
      .font(.system(size: size / 2, weight: .semibold, design: .rounded))
      .foregroundStyle(isTarget ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary))
      .frame(width: size, height: size)
      .background(Color.zoneAccent.opacity(isTarget ? 1 : 0), in: .circle)
      .glassEffect(.regular, in: .circle)
      .scaleEffect(isTarget ? 1.15 : 1)
      .animation(glide, value: isTarget)
      .position(
        x: zone.frame.midX,
        y: zone.frame.maxY - size / 2 - min(Self.distanceFromBottom, size / 2))
  }

  private var glide: Animation? { .glide(reducingMotion: reduceMotion) }
}

extension Animation {
  /// Nil where nothing may move.
  @MainActor fileprivate static func glide(reducingMotion: Bool) -> Animation? {
    AppLook.shared.settings.animates(reducingMotion: reducingMotion)
      ? .spring(duration: 0.32, bounce: 0.18) : nil
  }
}
