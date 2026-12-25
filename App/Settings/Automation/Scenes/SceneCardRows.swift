import SwiftUI
import ZoneModel

/// Cards of one width in rows. Not lazy, so that a search can scroll to any of them.
struct SceneCardRows<Item: Identifiable, Card: View>: View {
  private static var spacing: Double { 12 }

  let items: [Item]
  let narrowest: Double
  @ViewBuilder let card: (Item) -> Card

  @State private var width = 0.0

  var body: some View {
    let columns = CardRows.columns(across: width, narrowest: narrowest, spacing: Self.spacing)
    let rows = stride(from: 0, to: items.count, by: columns).map { start in
      Array(items[start..<min(start + columns, items.count)])
    }
    VStack(spacing: Self.spacing) {
      ForEach(rows, id: \.first?.id) { row in
        HStack(alignment: .top, spacing: Self.spacing) {
          ForEach(row) { card($0).frame(maxWidth: .infinity) }
          ForEach(row.count..<columns, id: \.self) { _ in
            Color.clear.frame(maxWidth: .infinity).frame(height: 0)
          }
        }
      }
    }
    .frame(maxWidth: .infinity)
    .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
  }
}
