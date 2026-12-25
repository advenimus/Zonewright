import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// All layouts as cards, with the one that a display uses marked.
struct LayoutCards: View {
  let model: EditorModel
  /// The one that a click on a card is for.
  let display: Display?
  let edit: (ZoneModel.Layout) -> Void
  let reach: (SettingRow) -> Void
  @Environment(WindowNavigation.self) private var navigation
  @Environment(ShortcutKeys.self) private var shortcuts

  var body: some View {
    let used = display.map { model.arranger.layoutOutsideFullScreen(on: $0).id }
    let board = shortcuts.board
    CardGrid(
      name: "Your layouts", all: model.library.layouts, narrowest: 236,
      hasFocusAtFirst: true, start: used,
      press: press, move: model.canEdit ? { model.moveLayout($0.id, to: $1) } : nil,
      reach: { reach(.layout($0)) }
    ) { layout in
      LayoutCard(
        layout: layout, shape: display?.usableArea.shape ?? 1.6, isUsed: layout.id == used,
        keys: board.state(of: WindowAction.switching(to: layout).id).keys?.shortcut.description,
        use: { use(layout) }, edit: { edit(layout) },
        move: model.canEdit ? { step(layout, by: $0) } : nil
      ) {
        menu(of: layout)
      }
      .settingsRow(.layout(layout), on: PageShape.card)
    }
  }

  @ViewBuilder private func menu(of layout: ZoneModel.Layout) -> some View {
    if let display {
      Button("Use") { use(layout) }
      if let space = model.arranger.currentSpace(of: display) {
        Button("Use only in this Space") { model.use(layout.id, in: space, on: display) }
      }
      if model.usesSpaceLayout(on: display) {
        Button("Use for the whole display") { model.useForWholeDisplay(layout.id, on: display) }
      }
    }
    Button("Edit") { edit(layout) }
    Divider()
    LayoutMenuItems(model: model, navigation: navigation, layout: layout)
  }

  private func use(_ layout: ZoneModel.Layout) {
    if let display { model.use(layout.id, on: display) }
  }

  private func press(_ key: CardKey, on layout: ZoneModel.Layout) -> Bool {
    switch key {
    case .use: use(layout)
    case .edit: edit(layout)
    case .delete:
      guard model.canDeleteLayouts else { return false }
      model.deleting = layout
    }
    return true
  }

  private func step(_ layout: ZoneModel.Layout, by places: Int) {
    guard let index = model.library.layouts.firstIndex(where: { $0.id == layout.id }) else {
      return
    }
    model.moveLayout(layout.id, to: index + places)
  }
}
