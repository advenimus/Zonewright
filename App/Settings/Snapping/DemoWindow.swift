import SwiftUI

/// A window of an app, with a few lines of text, on the desktop of the live picture.
struct DemoWindow: View {
  private static let lines = [0.7, 0.85, 0.6, 0.75, 0.4]
  private static let widestLine = 260.0

  let icon: Color
  let frame: CGRect
  /// Held above the others, as while it is dragged.
  var isLifted = false

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
    let line = min(max(frame.width - 20, 0), Self.widestLine)
    VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 6) {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
          .fill(icon.gradient)
          .frame(width: 14, height: 14)
        Capsule().fill(.primary.opacity(0.35)).frame(width: min(46, line / 2), height: 4)
      }
      .padding(.bottom, 3)
      ForEach(Self.lines, id: \.self) { share in
        Capsule().fill(.primary.opacity(0.22)).frame(width: line * share, height: 4)
      }
    }
    .padding(10)
    .frame(width: frame.width, height: frame.height, alignment: .topLeading)
    .background(.background, in: shape)
    .clipShape(shape)
    .overlay { shape.strokeBorder(.primary.opacity(0.18), lineWidth: 0.5) }
    .shadow(color: .black.opacity(isLifted ? 0.35 : 0.15), radius: isLifted ? 14 : 4, y: 4)
    .offset(x: frame.minX, y: frame.minY)
  }
}
