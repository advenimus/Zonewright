import Library
import SwiftUI

/// Scrolls the page in it to the row that the window was sent to, and lets that row mark itself for a
/// moment. The moment is kept here, as a row that scrolls out of sight and back is made anew.
struct FoundRowScroller<Content: View>: View {
  private static var timeMarked: Duration { .seconds(2) }

  let found: WindowPlace.Found?
  @ViewBuilder let content: Content
  @State private var marked: WindowPlace.Found?
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    ScrollViewReader { scroller in
      content
        .environment(\.foundSettingRow, found)
        .environment(\.markedSettingRow, marked)
        .task(id: found) {
          marked = found
          guard let found else { return }
          // A page that was just chosen has no rows to scroll to before its first layout.
          await Task.yield()
          scroller.scrollTo(found.rowID, anchor: .center)
          try? await Task.sleep(for: Self.timeMarked)
          guard !Task.isCancelled else { return }
          withAnimation(reducesMotion ? nil : .easeOut(duration: 0.5)) { marked = nil }
        }
    }
  }
}
