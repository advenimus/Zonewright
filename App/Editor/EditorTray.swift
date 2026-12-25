import SwiftUI
import ZoneModel

/// The other layouts, to go on with, and a new one.
struct EditorTray: View {
  private static let largestPicture = CGSize(width: 128, height: 52)

  let model: EditorModel
  @Environment(WindowNavigation.self) private var navigation

  var body: some View {
    let size = Self.largestPicture.fitting(shape: model.canvas.width / model.canvas.height)
    ScrollViewReader { scroller in
      ScrollView(.horizontal) {
        HStack(alignment: .top, spacing: 6) {
          ForEach(model.library.layouts) { layout in
            LayoutTile(layout: layout, size: size, isChosen: layout.id == model.layout.id) {
              model.open(layout.id)
            }
            .contextMenu {
              LayoutMenuItems(model: model, navigation: navigation, layout: layout)
            }
            .id(layout.id)
          }
          NewLayoutTile(size: size) { model.sheet = .newLayout }
            .disabled(!model.canEdit)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
      }
      .scrollIndicators(.never)
      .onChange(of: model.layout.id, initial: true) { scroller.scrollTo(model.layout.id) }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .fixedSize(horizontal: false, vertical: true)
    .background(PageGrey.card)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Layouts")
  }
}
