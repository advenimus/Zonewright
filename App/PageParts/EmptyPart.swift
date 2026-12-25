import SwiftUI

/// A part of a page with nothing in it yet: what would be there, drawn, and the way to make the first.
struct EmptyPart<Picture: View, Action: View>: View {
  private static var picture: CGSize { CGSize(width: 112, height: 48) }

  let text: String
  @ViewBuilder let picture: Picture
  @ViewBuilder let action: Action

  var body: some View {
    HStack(spacing: 18) {
      picture
        .frame(width: Self.picture.width, height: Self.picture.height)
        .opacity(0.75)
        .accessibilityHidden(true)
      Text(text)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 330, alignment: .leading)
      Spacer(minLength: 8)
      action
    }
    .padding(16)
    .frame(maxWidth: .infinity)
    .overlay {
      PageShape.card.strokeBorder(
        PageGrey.quietZone, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
    }
  }
}
