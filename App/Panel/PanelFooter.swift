import Arranging
import SwiftUI

/// The ways into the window, and the menu with everything that is used less.
struct PanelFooter: View {
  let model: PanelModel

  var body: some View {
    VStack(spacing: 10) {
      PageLine()
      HStack(spacing: 4) {
        button(.editLayouts, "Edit layouts", keys: "⌘E")
        button(.settings, "Settings", keys: "⌘,")
        Spacer(minLength: 0)
        PanelSpotButton(model: model, spot: .more, name: "More", cornerRadius: 8) {
          Image(systemName: "ellipsis")
            .fontWeight(.semibold)
            .frame(width: 30, height: 28)
        }
        .help("More")
        .onGeometryChange(for: CGRect.self) {
          $0.frame(in: .global)
        } action: {
          model.menuButton = $0
        }
      }
      .padding(.horizontal, 10)
    }
    .padding(.bottom, 10)
  }

  private func button(_ spot: PanelSpot, _ title: String, keys: String) -> some View {
    PanelSpotButton(model: model, spot: spot, name: title, cornerRadius: 8) {
      HStack(spacing: 7) {
        Text(title).fontWeight(.medium)
        KeysText(keys)
      }
      .padding(.horizontal, 8)
      .frame(height: 28)
    }
  }
}
