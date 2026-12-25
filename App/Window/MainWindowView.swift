import Library
import SwiftUI

/// The two tabs, and what the chosen one shows.
struct MainWindowView: View {
  @Bindable var navigation: WindowNavigation
  let editor: EditorModel

  var body: some View {
    ZStack {
      switch navigation.place.page.tab {
      case .layouts: LayoutsTab(model: editor)
      case .settings: SettingsTab(navigation: navigation, arranger: editor.arranger)
      }
    }
    .frame(minWidth: 920, maxWidth: .infinity, minHeight: 460, maxHeight: .infinity)
    .background(PageGrey.page, ignoresSafeAreaEdges: .all)
    // The tabs say where the window is. The title is for the Window menu and VoiceOver.
    .toolbar(removing: .title)
    .toolbar {
      ToolbarItem(placement: .principal) {
        Picker("Page", selection: tab) {
          ForEach(WindowTab.allCases, id: \.self) { Text($0.title) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
      }
    }
  }

  private var tab: Binding<WindowTab> {
    Binding(get: { navigation.place.page.tab }, set: { navigation.place.show(tab: $0) })
  }
}
