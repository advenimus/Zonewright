import Arranging
import SwiftUI

/// The open palette as the Arranger has it now.
struct PaletteContent: View {
  let arranger: Arranger
  let choose: (PaletteChoice) -> Void

  var body: some View {
    if let palette = arranger.palette {
      PaletteView(
        layoutName: palette.layoutName, usableArea: palette.usableArea, zones: palette.zoneFrames,
        highlight: palette.highlight, choose: choose)
    }
  }
}
