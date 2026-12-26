import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// The displays with the layout each one uses, all layouts as cards and whether their names show, the
/// templates, and the layouts of the Spaces.
struct LayoutsPage: View {
  let model: EditorModel
  @Environment(WindowNavigation.self) private var navigation
  @Environment(\.appearsActive) private var appearsActive
  @State private var chosenDisplay: DisplayID?

  private var arranger: Arranger { model.arranger }

  /// The one that a click on a layout is for.
  private var display: Display? {
    arranger.displays.first { $0.id == chosenDisplay } ?? arranger.displays.first
  }

  var body: some View {
    ScrollViewReader { scroller in
      Page {
        LayoutProblems(arranger: arranger)
        if !arranger.displays.isEmpty {
          DisplayPictures(arranger: arranger, chosen: display?.id) { chosenDisplay = $0 }
            .settingsRow(.displayLayouts, on: PageShape.card)
        }
        PagePart("Your layouts") {
          LayoutCards(model: model, display: display, edit: edit) { scroller.scrollTo($0.id) }
          PageGroup { SwitchRow(row: .layoutNames, isOn: showsLayoutNames) }
        } trailing: {
          HStack(spacing: 6) {
            NewLayoutMenu(model: model, display: display) { showEditor() }
            DotsMenu("Import and export") { SharingMenuItems(model: model) }
          }
        }
        TemplatesPart(model: model, display: display)
        SpacesPart(arranger: arranger, failure: Bindable(model).failure)
      }
    }
    // On appearing, and on each return to the window, as from Mission Control.
    .task(id: appearsActive) { await arranger.refreshDisplays() }
  }

  private var showsLayoutNames: Binding<Bool> {
    Binding(
      get: { arranger.showsLayoutNames },
      set: {
        arranger.showsLayoutNames = $0
        Preferences().showsLayoutNames = $0
      })
  }

  private func edit(_ layout: ZoneModel.Layout) {
    model.open(layout.id)
    showEditor()
  }

  /// Drawn in the shape of the display that the page is about.
  private func showEditor() {
    if let display { model.canvasChoice = .display(display.id) }
    navigation.place.showEditor()
  }
}
