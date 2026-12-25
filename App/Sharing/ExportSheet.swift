import SwiftUI
import ZoneModel

/// Which layouts go into a file.
struct ExportSheet: View {
  let model: EditorModel
  @Environment(\.dismiss) private var dismiss
  @State private var picked: Set<LayoutID>
  @State private var problem: String?

  init(model: EditorModel) {
    self.model = model
    _picked = State(initialValue: Set(model.library.layouts.map(\.id)))
  }

  private var chosen: [ZoneModel.Layout] {
    model.library.layouts.filter { picked.contains($0.id) }
  }

  var body: some View {
    LayoutPickSheet(
      title: "Export Layouts",
      message: "Tick the layouts to save in a file.",
      layouts: model.library.layouts, picked: $picked,
      problems: problem.map { [$0] } ?? [],
      confirmTitle: SharingText.exportButton(chosen.count),
      confirm: export)
  }

  private func export() {
    Task {
      do throws(LayoutFileError) {
        if try await model.export(chosen) { dismiss() }
      } catch {
        let message = SharingText.cannotExport(because: error)
        problem = message
        AccessibilityNotification.Announcement(message).post()
      }
    }
  }
}
