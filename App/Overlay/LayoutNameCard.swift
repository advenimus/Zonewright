import SwiftUI
import ZoneModel

/// A small pane of glass with a layout's picture and name.
struct LayoutNameCard: View {
  private static let longestName = 320.0

  let layout: ZoneModel.Layout

  var body: some View {
    HStack(spacing: 16) {
      LayoutPicture(zones: layout.zones, lit: .all)
        .frame(width: 64, height: 40)
      Text(layout.name)
        .font(.title2.weight(.semibold))
        .lineLimit(1)
        .truncationMode(.tail)
        .frame(maxWidth: Self.longestName)
        .fixedSize()
    }
    .padding(.horizontal, 22)
    .padding(.vertical, 18)
    .glassEffect(.regular, in: .rect(cornerRadius: 24, style: .continuous))
    // Room for the shadow of the glass.
    .padding(24)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Layout \(layout.name)")
  }
}

#Preview { LayoutNameCard(layout: .mainAndSidebar) }
