import Arranging
import Library
import SwiftUI

/// What happens by itself or all at once: scenes, display profiles, app rules and links.
struct AutomationSettings: View {
  let arranger: Arranger

  var body: some View {
    Page {
      ForEach(arranger.library.notices, id: \.self) { LibraryNoticeBanner(notice: $0) }
      ScenesSettings(arranger: arranger)
      ProfilesSettings(arranger: arranger)
      AppRulesSettings(arranger: arranger)
      MoreOptions(on: .automation) {
        PageGroup { LinkActionsRow(arranger: arranger) }
      }
    }
  }
}
