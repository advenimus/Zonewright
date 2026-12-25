import Arranging
import Library
import SwiftUI

/// How zones and Zonewright itself look, with a picture of it beside the choices.
struct LookPart: View {
  private static let pictureWidth = 236.0

  let arranger: Arranger

  @Bindable private var look = AppLook.shared

  var body: some View {
    PagePart("Look") {
      HStack(alignment: .top, spacing: 0) {
        choices
        LookPicture(arranger: arranger)
          .frame(width: Self.pictureWidth)
          .frame(maxHeight: .infinity)
      }
      // As tall as the choices.
      .fixedSize(horizontal: false, vertical: true)
      .background(PageGrey.card)
      .clipShape(PageShape.card)
    }
  }

  private var choices: some View {
    VStack(alignment: .leading, spacing: 0) {
      AppearanceTiles(appearance: $look.settings.appearance)
        .padding(PageRowSpace.side)
        .frame(maxWidth: .infinity, alignment: .leading)
        .settingsRow(.appearance, on: PageShape.card)
      line
      PageRow(row: .accent) { AccentRow(accent: $look.settings.accent) }
        .help("Marks zones while you drag, in the editor and in previews.")
      line
      SwitchRow(row: .zoneNumbers, isOn: $look.settings.showsZoneNumbers)
      line
      SwitchRow(
        row: .animation,
        note: "The highlight glides to where the window would land. Off while Reduce Motion is on.",
        isOn: $look.settings.animatesSnaps)
    }
  }

  private var line: some View { PageLine().padding(.leading, PageRowSpace.side) }
}
