import SwiftUI
import ZoneModel

/// A frosted strip along the line with a small glass grip in its middle.
struct DividerView: View {
  private static let lineWidth = 4.0
  private static let gripWidth = 6.0
  private static let gripLength = 56.0
  /// Of the line, so that a short one is not all grip.
  private static let largestGripShare = 0.5

  let picture: DividerPicture
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    GeometryReader { geometry in
      let isVertical = picture.axis == .vertical
      let length = isVertical ? geometry.size.height : geometry.size.width
      let grip = min(Self.gripLength, length * Self.largestGripShare)
      ZStack {
        line.frame(
          width: isVertical ? Self.lineWidth : nil, height: isVertical ? nil : Self.lineWidth)
        gripPane.frame(
          width: isVertical ? Self.gripWidth : grip, height: isVertical ? grip : Self.gripWidth)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: picture.isDragged)
    .ignoresSafeArea()
    .accessibilityHidden(true)
  }

  private var line: some View {
    Rectangle()
      .fill(Color.zoneAccent.opacity(contrast == .increased ? 1 : picture.isDragged ? 0.8 : 0.42))
      .background(.ultraThinMaterial)
      .overlay { Rectangle().strokeBorder(.white.opacity(0.65), lineWidth: 0.5) }
  }

  private var gripPane: some View {
    Color.clear
      // Painted, because glass drops its own tint while its app is inactive, as Zonewright is.
      .background(Color.zoneAccent.opacity(picture.isDragged ? 1 : 0.8), in: .capsule)
      .glassEffect(.regular, in: .capsule)
      .overlay { Capsule().strokeBorder(.white.opacity(0.8), lineWidth: 0.5) }
  }
}
