import Library
import SwiftUI

/// The one place on a page for what few people change. Closed at first. A search opens it for a row
/// that is marked as in there, see `SettingRow.isInMoreOptions`.
struct MoreOptions<Content: View>: View {
  let page: WindowPage
  let content: Content
  @Environment(WindowNavigation.self) private var navigation
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  init(on page: WindowPage, @ViewBuilder content: () -> Content) {
    self.page = page
    self.content = content()
  }

  var body: some View {
    let isOpen = navigation.place.pagesShowingMore.contains(page)
    VStack(alignment: .leading, spacing: 10) {
      Button {
        withAnimation(reducesMotion ? nil : .easeOut(duration: 0.18)) {
          navigation.place.setShowsMore(!isOpen, on: page)
        }
      } label: {
        HStack(spacing: 7) {
          Image(systemName: "chevron.right")
            .font(.caption.weight(.bold))
            .foregroundStyle(.secondary)
            .rotationEffect(.degrees(isOpen ? 90 : 0))
          Text("More options").fontWeight(.medium)
        }
        .contentShape(.rect)
      }
      .buttonStyle(.plain)
      .accessibilityValue(isOpen ? "Open" : "Closed")
      if isOpen { content }
    }
  }
}
