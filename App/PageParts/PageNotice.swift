import SwiftUI

/// Says on top of a page what is wrong, with the way to fix it.
struct PageNotice<Actions: View>: View {
  let title: String
  let text: String?
  let symbol: String
  let actions: Actions

  init(
    _ title: String, text: String? = nil, symbol: String = "exclamationmark.triangle.fill",
    @ViewBuilder actions: () -> Actions = EmptyView.init
  ) {
    self.title = title
    self.text = text
    self.symbol = symbol
    self.actions = actions()
  }

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 12) {
      Image(systemName: symbol)
        .font(.title3)
        .foregroundStyle(Color.trouble)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .fontWeight(.semibold)
          .fixedSize(horizontal: false, vertical: true)
        if let text { PageNote(text) }
      }
      .accessibilityElement(children: .combine)
      Spacer(minLength: 8)
      actions
    }
    .padding(PageRowSpace.side)
    .background(Color.trouble.opacity(0.12), in: PageShape.card)
  }
}
