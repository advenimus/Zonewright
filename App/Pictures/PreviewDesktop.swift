import SwiftUI

/// A stretch of desktop that small pictures of zones are drawn on.
struct PreviewDesktop<Content: View>: View {
  let size: CGSize
  @ViewBuilder let content: Content

  var body: some View {
    ZStack(alignment: .topLeading) {
      DrawnWallpaper()
      content
    }
    .frame(width: size.width, height: size.height)
    .clipShape(.rect)
    .overlay { Rectangle().strokeBorder(.primary.opacity(0.2), lineWidth: 1) }
    .accessibilityHidden(true)
  }
}
