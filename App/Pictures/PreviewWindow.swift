import SwiftUI

/// A window with a few lines of text, for small pictures of a desktop.
struct PreviewWindow: View {
  private static let lines = [0.65, 0.9, 0.75, 0.5, 0.85, 0.35]

  private static let widestEdge = 12.0

  let frame: CGRect

  var body: some View {
    let edge = min(Self.widestEdge, frame.width / 8)
    VStack(alignment: .leading, spacing: 7) {
      ForEach(Self.lines, id: \.self) { share in
        Capsule().fill(.primary.opacity(0.7)).frame(
          width: (frame.width - 2 * edge) * share, height: 4)
      }
    }
    .padding(edge)
    .frame(width: frame.width, height: frame.height, alignment: .topLeading)
    .background(.background, in: .rect(cornerRadius: 6))
    .offset(x: frame.minX, y: frame.minY)
  }
}
