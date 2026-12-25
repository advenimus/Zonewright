import Library
import SwiftUI

/// The layouts, or the editor in their place, and what either of them asks or says.
struct LayoutsTab: View {
  @Bindable var model: EditorModel
  @Environment(WindowNavigation.self) private var navigation
  @Environment(\.accessibilityReduceMotion) private var reducesMotion
  @State private var isUnderFiles = false

  var body: some View {
    ZStack {
      if navigation.place.isEditing {
        EditorView(model: model).transition(.opacity)
      } else {
        FoundRowScroller(found: navigation.place.found) { LayoutsPage(model: model) }
          .navigationTitle(WindowPage.layouts.title)
          .transition(.opacity)
      }
    }
    .animation(
      reducesMotion ? nil : .easeOut(duration: 0.15), value: navigation.place.isEditing
    )
    .overlay {
      if isUnderFiles {
        Rectangle().strokeBorder(Color.zoneAccent, lineWidth: 4).allowsHitTesting(false)
      }
    }
    .overlay(alignment: .top) { ConfirmationPill(confirmation: $model.confirmation) }
    .sheet(item: $model.sheet) { sheet in
      switch sheet {
      case .newLayout: NewLayoutSheet(model: model) { navigation.place.showEditor() }
      case .export: ExportSheet(model: model)
      case .importing(let offer): ImportSheet(model: model, offer: offer)
      case .importingShortcuts(let offer): ShortcutImportSheet(model: model, offer: offer)
      }
    }
    .dropDestination(for: URL.self) { urls, _ in
      model.offerImport(of: urls.filter(\.isFileURL))
      return true
    } isTargeted: {
      isUnderFiles = $0
    }
    .renameLayoutAlert($model.renaming, name: $model.newName) { model.renameLayout($0, to: $1) }
    .deleteLayoutDialog($model.deleting, of: model.arranger) { model.deleteLayout($0) }
    .alert("Layouts", isPresented: $model.failure.isPresent(), presenting: model.failure) { _ in
    } message: {
      Text($0)
    }
  }
}
