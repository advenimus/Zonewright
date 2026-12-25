import SwiftUI

/// Rows on one card, with a line between each two.
struct PageGroup<Content: View>: View {
  @ViewBuilder let content: Content

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Group(subviews: content) { rows in
        ForEach(rows) { row in
          if row.id != rows.first?.id { PageLine().padding(.leading, PageRowSpace.side) }
          row
        }
      }
    }
    .background(PageGrey.card, in: PageShape.card)
  }
}

struct PageLine: View {
  var body: some View {
    Rectangle().fill(PageGrey.hairline).frame(height: 1)
  }
}

enum PageRowSpace {
  static let side = 14.0
  static let above = 8.0
  static let lowest = 40.0
}
