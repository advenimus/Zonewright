import Library
import SwiftUI

extension EnvironmentValues {
  /// The row that a search led to. Being led there again is another visit.
  @Entry var foundSettingRow: WindowPlace.Found?
  /// The same, only for the moment that the row is marked.
  @Entry var markedSettingRow: WindowPlace.Found?
}

extension View {
  /// Lets a search scroll to this row and mark it, a little outside its edges.
  func settingsRow(_ row: SettingRow) -> some View {
    modifier(
      SettingsRowMark(rowID: row.id, shape: RoundedRectangle(cornerRadius: 8), room: 6))
  }

  /// The same for a row or card that has a shape of its own.
  func settingsRow(_ row: SettingRow, on shape: RoundedRectangle) -> some View {
    modifier(SettingsRowMark(rowID: row.id, shape: shape, room: 0))
  }
}

/// Yellow, as macOS marks what a search found. A border in the accent colour means in use.
private struct SettingsRowMark: ViewModifier {
  let rowID: SettingRow.ID
  let shape: RoundedRectangle
  let room: Double

  @Environment(\.markedSettingRow) private var marked
  @Environment(\.colorSchemeContrast) private var contrast
  @AccessibilityFocusState private var hasVoiceOver: Bool

  func body(content: Content) -> some View {
    content
      .overlay {
        if marked?.rowID == rowID {
          let highlight = Color(nsColor: .findHighlightColor)
          shape.fill(highlight.opacity(0.25))
            .strokeBorder(contrast == .increased ? .primary : highlight, lineWidth: 3)
            .padding(-room)
            .allowsHitTesting(false)
        }
      }
      .accessibilityFocused($hasVoiceOver)
      .onChange(of: marked, initial: true) { if marked?.rowID == rowID { hasVoiceOver = true } }
      .id(rowID)
  }
}
