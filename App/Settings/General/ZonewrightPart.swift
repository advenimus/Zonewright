import Arranging
import DesktopKit
import Library
import SwiftUI

/// The app itself: how it starts, sync and access.
struct ZonewrightPart: View {
  let arranger: Arranger
  let sync: CloudSync?

  var body: some View {
    PagePart("Zonewright") {
      PageGroup {
        LoginRows()
        if let sync { SyncRows(sync: sync) }
        PageRow(row: .access, note: AccessMessage.status(of: arranger.access)) {
          Button("Open System Settings") { SystemSettingsPage.accessibility.open() }
        }
      }
    }
  }
}
