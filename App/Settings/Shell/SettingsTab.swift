import Arranging
import Library
import SwiftUI

/// The sections of the settings beside the one that is open.
struct SettingsTab: View {
  let navigation: WindowNavigation
  let arranger: Arranger

  var body: some View {
    HStack(spacing: 0) {
      SettingsSidebar(navigation: navigation, arranger: arranger)
        .frame(width: 212)
      Rectangle().fill(PageGrey.hairline).frame(width: 1)
      section
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Else it scrolls on over the line and behind the tabs.
        .clipped()
    }
    .overlay(alignment: .top) { PageLine() }
    .navigationTitle(navigation.place.page.title)
  }

  private var section: some View {
    FoundRowScroller(found: navigation.place.found) {
      switch navigation.place.page {
      // The other tab has this page.
      case .layouts: EmptyView()
      case .general: GeneralSettings(arranger: arranger)
      case .snapping: SnappingSettings(arranger: arranger)
      case .shortcuts: ShortcutsSettings()
      case .automation: AutomationSettings(arranger: arranger)
      case .about: AboutSettings(arranger: arranger)
      }
    }
  }
}
