import Library
import SwiftUI
import ZoneModel

/// What can be done with a whole layout, wherever it is shown.
struct LayoutMenuItems: View {
  let model: EditorModel
  let navigation: WindowNavigation
  let layout: ZoneModel.Layout

  var body: some View {
    Button("Rename…") { model.askForName(of: layout) }
      .disabled(!model.canEdit)
    Button("Duplicate") { model.duplicateLayout(layout.id) }
      .disabled(!model.canEdit)
    Button("Set a shortcut…") {
      if let row = model.shortcuts.rows.first(where: { $0.id == shortcut }) {
        navigation.place.show(row, on: .shortcuts)
      }
    }
    Divider()
    Button("Copy link") { model.copyLink(to: layout) }
    Button("Export…") { Task { await model.exportOne(layout) } }
    Divider()
    Button("Delete…", role: .destructive) { model.deleting = layout }
      .disabled(!model.canDeleteLayouts)
  }

  private var shortcut: String { WindowAction.switching(to: layout).id }
}

/// Bringing layouts in, and saving several to a file.
struct SharingMenuItems: View {
  let model: EditorModel

  var body: some View {
    Button("Import…") { Task { await model.chooseFilesToImport() } }
      .disabled(!model.canEdit)
    Button("Export layouts…") { model.sheet = .export }
    Button("Add from copied link") { model.addFromCopiedLink() }
      .disabled(!model.canEdit)
  }
}
