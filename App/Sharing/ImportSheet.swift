import SwiftUI
import ZoneModel

/// What is in the files, shown before anything is added.
struct ImportSheet: View {
  let model: EditorModel
  let offer: ImportOffer
  @Environment(\.dismiss) private var dismiss
  @State private var picked: Set<LayoutID>

  init(model: EditorModel, offer: ImportOffer) {
    self.model = model
    self.offer = offer
    _picked = State(initialValue: Set(offer.layouts.map(\.id)))
  }

  private var chosen: [ZoneModel.Layout] {
    offer.layouts.filter { picked.contains($0.id) }
  }

  var body: some View {
    let names = Dictionary(
      uniqueKeysWithValues: zip(chosen.map(\.id), model.library.names(forAdding: chosen)))
    LayoutPickSheet(
      title: "Import Layouts",
      message: "Tick the layouts to add. The ones you have stay as they are.",
      layouts: offer.layouts, picked: $picked,
      note: { layout in
        guard let new = names[layout.id], new != layout.name else { return nil }
        return SharingText.renamed(from: layout.name, to: new)
      },
      problems: model.canEdit
        ? offer.problems
        : offer.problems + [LayoutsText.message(for: .readOnly)],
      confirmTitle: SharingText.importButton(picked.count), canConfirm: model.canEdit
    ) {
      model.addImported(chosen)
      dismiss()
    }
  }
}
