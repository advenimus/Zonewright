import SwiftUI

/// A page of the window that scrolls. Its parts stand under each other.
struct Page<Content: View>: View {
  private static var side: Double { 28 }

  @ViewBuilder let content: Content

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 26) { content }
        .padding(.horizontal, Self.side)
        .padding(.top, 24)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .scrollEdgeEffectStyle(.soft, for: .top)
  }
}

/// A part of a page: its title, a line under it when it needs one, a way to add to it at the right,
/// and what is in it.
struct PagePart<Trailing: View, Content: View>: View {
  let title: String
  let note: String?
  let content: Content
  let trailing: Trailing

  init(
    _ title: String, note: String? = nil, @ViewBuilder content: () -> Content,
    @ViewBuilder trailing: () -> Trailing = EmptyView.init
  ) {
    self.title = title
    self.note = note
    self.content = content()
    self.trailing = trailing()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .firstTextBaseline, spacing: 10) {
        VStack(alignment: .leading, spacing: 2) {
          Text(title)
            .font(.title3.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
          if let note { PageNote(note) }
        }
        Spacer(minLength: 0)
        trailing
      }
      content
    }
  }
}

/// A line of help under a title.
struct PageNote: View {
  let text: String

  init(_ text: String) {
    self.text = text
  }

  var body: some View {
    Text(text)
      .font(.callout)
      .foregroundStyle(.secondary)
      .fixedSize(horizontal: false, vertical: true)
  }
}
