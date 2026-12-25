import Arranging
import SwiftUI
import ZoneModel

/// A group of actions that opens and closes. Closed, it shows a few of its pictures.
struct ShortcutGroupCard: View {
  private static var previews: Int { 4 }
  private static var preview: CGSize { CGSize(width: 34, height: 18) }
  /// Narrower than this, a column has no room for both a title and a recorder.
  private static var twoColumns: Double { 600 }
  private static var columnSpacing: Double { 24 }

  let section: ShortcutList.Section
  /// Those that show now, and all there are in the group.
  let actions: [WindowAction]
  let inGroup: [WindowAction]
  let board: ShortcutBoard
  let toggle: () -> Void

  @Environment(ShortcutKeys.self) private var keys
  @State private var width = 0.0
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header
      if section.isOpen {
        rows
          .padding(.horizontal, PageRowSpace.side)
          .padding(.bottom, 10)
      }
    }
    .background(PageGrey.card, in: PageShape.card)
  }

  private var header: some View {
    Button {
      withAnimation(reducesMotion ? nil : .easeOut(duration: 0.18)) { toggle() }
    } label: {
      HStack(spacing: 12) {
        if section.canClose {
          Image(systemName: "chevron.right")
            .font(.caption.weight(.bold))
            .foregroundStyle(.secondary)
            .rotationEffect(.degrees(section.isOpen ? 90 : 0))
            .frame(width: 10)
            .accessibilityHidden(true)
        }
        Text(section.title).fontWeight(.semibold).lineLimit(1)
        Spacer(minLength: 10)
        if !section.isOpen { pictures }
        if section.warningCount > 0 {
          HStack(spacing: 4) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(section.warningCount, format: .number).monospacedDigit()
          }
          .font(.callout)
          .foregroundStyle(Color.trouble)
          .help(ShortcutsText.warnings(section.warningCount))
        }
        Text(ShortcutsText.set(section.setCount))
          .font(.callout.monospacedDigit())
          .foregroundStyle(.secondary)
          .frame(minWidth: 60, alignment: .trailing)
      }
      .padding(.horizontal, PageRowSpace.side)
      .frame(height: 42)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .allowsHitTesting(section.canClose)
    .accessibilityLabel(spokenName)
    .accessibilityValue(section.isOpen ? "Open" : "Closed")
    .accessibilityAddTraits(.isHeader)
  }

  private var spokenName: String {
    let warnings = section.warningCount > 0 ? ShortcutsText.warnings(section.warningCount) : nil
    return [section.title, ShortcutsText.set(section.setCount), warnings].compactMap { $0 }
      .joined(separator: ", ")
  }

  private var pictures: some View {
    let shown = inGroup.map { ActionPicture($0.command) }
      .filter { if case .symbol = $0 { false } else { true } }
      .prefix(Self.previews)
    return HStack(spacing: 5) {
      ForEach(Array(shown.enumerated()), id: \.offset) { _, picture in
        ActionPictureView(
          picture: picture, arranger: keys.arranger, size: Self.preview, isQuiet: true)
      }
    }
  }

  /// Not lazy, so that a search can scroll to any row of an open group.
  private var rows: some View {
    let columns = width >= Self.twoColumns ? 2 : 1
    let lines = stride(from: 0, to: actions.count, by: columns).map { start in
      Array(actions[start..<min(start + columns, actions.count)])
    }
    return VStack(alignment: .leading, spacing: 2) {
      ForEach(lines, id: \.first?.id) { line in
        HStack(alignment: .top, spacing: Self.columnSpacing) {
          ForEach(line) { action in
            ShortcutRow(action: action, state: board.state(of: action.id), group: section.title)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
          if line.count < columns {
            Color.clear.frame(maxWidth: .infinity).frame(height: 0)
          }
        }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
  }
}
