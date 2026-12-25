import SwiftUI

/// Lit with the accent colour under the pointer.
struct LitButtonStyle<Outline: Shape>: ButtonStyle {
  let shape: Outline

  func makeBody(configuration: Configuration) -> some View {
    Lit(configuration: configuration, shape: shape)
  }

  private struct Lit: View {
    let configuration: Configuration
    let shape: Outline
    @State private var isHovered = false

    var body: some View {
      let isLit = isHovered || configuration.isPressed
      configuration.label
        .foregroundStyle(isLit ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Painted, because glass drops its own tint while its app is inactive, as Zonewright is.
        .background(
          isLit ? Color.zoneAccent.opacity(0.85) : Color.primary.opacity(0.07), in: shape
        )
        .contentShape(shape)
        .onHover { isHovered = $0 }
    }
  }
}
