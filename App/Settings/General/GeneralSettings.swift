import Arranging
import DesktopKit
import Library
import SwiftUI

struct GeneralSettings: View {
  let arranger: Arranger
  /// Missing in a build that has no right to use iCloud.
  @Environment(CloudSync.self) private var sync: CloudSync?

  var body: some View {
    Page {
      if arranger.access == Access.none { accessNotice }
      LookPart(arranger: arranger)
      FocusModePart(arranger: arranger)
      ZonewrightPart(arranger: arranger, sync: sync)
      GeneralMoreOptions(sync: sync)
    }
  }

  private var accessNotice: some View {
    PageNotice(
      "Zonewright cannot move windows", text: "macOS lets an app do that only after you allow it."
    ) {
      Button("Open System Settings") { SystemSettingsPage.accessibility.open() }
    }
  }
}
