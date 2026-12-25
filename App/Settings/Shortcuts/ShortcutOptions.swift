import Library
import SwiftUI
import ZoneModel

/// The default keys, and the way back to them.
struct ShortcutOptions: View {
  @Environment(ShortcutKeys.self) private var keys
  @State private var confirmsResetAll = false
  @State private var failure: LibraryError?

  var body: some View {
    let changes = keys.arranger.library.shortcuts.count
    MoreOptions(on: .shortcuts) {
      PageGroup {
        PageRow(row: .defaultKeys, note: ShortcutsText.defaultKeysNote) {
          Picker(SettingRow.defaultKeys.title, selection: defaultSet) {
            ForEach(DefaultShortcutSet.allCases, id: \.self) { Text($0.title) }
          }
          .labelsHidden()
          .fixedSize()
        }
        PageRow(row: .resetKeys, note: ShortcutsText.changes(changes)) {
          Button("Reset all…") { confirmsResetAll = true }
            .disabled(changes == 0)
        }
      }
    }
    .alert("Reset all shortcuts to their defaults?", isPresented: $confirmsResetAll) {
      Button("Reset All", role: .destructive) {
        do throws(LibraryError) { try keys.resetAll() } catch { failure = error }
      }
    } message: {
      Text("The shortcuts you chose are removed.")
    }
    .alert(
      failure.map(ShortcutsText.message) ?? "",
      isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
    ) {}
  }

  private var defaultSet: Binding<DefaultShortcutSet> {
    Binding(get: { keys.defaultSet }, set: { keys.use($0) })
  }
}
