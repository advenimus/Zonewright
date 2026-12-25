import Arranging
import DesktopKit
import Library
import SwiftUI

/// Shows while macOS window tiling competes, with a button that turns those switches off.
struct TilingNotice: View {
  let arranger: Arranger

  var body: some View {
    let competing = arranger.competingTiling
    let staysOn = arranger.competingTilingStaysOn
    if !competing.isEmpty {
      PageNotice(
        SettingRow.tiling.title,
        text: staysOn ? SnappingText.tilingStaysOn : SnappingText.explanation(of: competing)
      ) {
        if staysOn {
          Button("Open System Settings") { SystemSettingsPage.desktopAndDock.open() }
        } else {
          Button("Turn off macOS tiling") {
            Task { await arranger.turnOffCompetingTiling() }
          }
        }
      }
      .settingsRow(.tiling, on: PageShape.card)
    }
  }
}
