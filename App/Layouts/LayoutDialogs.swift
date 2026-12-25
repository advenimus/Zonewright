import Arranging
import SwiftUI
import ZoneModel

/// What is asked before a layout is renamed or deleted, wherever that is offered.
extension View {
  /// Asks for a new name while `layout` holds one. `name` is what the field starts with.
  func renameLayoutAlert(
    _ layout: Binding<ZoneModel.Layout?>, name: Binding<String>,
    rename: @escaping (LayoutID, String) -> Void
  ) -> some View {
    alert("Rename Layout", isPresented: layout.isPresent(), presenting: layout.wrappedValue) {
      layout in
      TextField("Name", text: name)
      Button("Rename") { rename(layout.id, name.wrappedValue) }
      Button("Cancel", role: .cancel) {}
    }
  }

  func deleteLayoutDialog(
    _ layout: Binding<ZoneModel.Layout?>, of arranger: Arranger,
    delete: @escaping (LayoutID) -> Void
  ) -> some View {
    confirmationDialog(
      "Delete \(layout.wrappedValue?.name ?? "layout")?", isPresented: layout.isPresent(),
      presenting: layout.wrappedValue
    ) { layout in
      Button("Delete", role: .destructive) { delete(layout.id) }
    } message: { layout in
      Text(LayoutsText.deleteWarning(for: layout, of: arranger))
    }
  }
}

extension Binding {
  /// Whether an optional holds something. Setting it to false empties it.
  @MainActor
  func isPresent<Wrapped>() -> Binding<Bool> where Value == Wrapped? {
    Binding<Bool>(get: { wrappedValue != nil }, set: { if !$0 { wrappedValue = nil } })
  }
}
