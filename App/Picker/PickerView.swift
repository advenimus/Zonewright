import Arranging
import SwiftUI
import ZoneModel

/// The zones of a display in small, with halves and fill under them.
struct PickerView: View {
  private static let cornerRadius = 14.0

  let zones: [Zone]
  let mapSize: CGSize
  let pick: (GreenPicker.Choice) -> Void

  var body: some View {
    VStack(spacing: GreenPicker.spacing) {
      ZoneMap(zones: zones, restingOpacity: 0.07, litOpacity: 0.85) { pick(.zone($0)) }
        .frame(width: mapSize.width, height: mapSize.height)
      HStack(spacing: 4) {
        ForEach(SnapPalette.parts, id: \.self) { part in
          Button {
            pick(.part(part))
          } label: {
            Image(systemName: part.symbol).font(.system(size: 18))
          }
          .buttonStyle(LitButtonStyle(shape: RoundedRectangle(cornerRadius: 6)))
          .accessibilityLabel(part.name)
          .help(part.name)
        }
      }
      .frame(width: GreenPicker.width - 2 * GreenPicker.padding, height: GreenPicker.rowHeight)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.regularMaterial, in: .rect(cornerRadius: Self.cornerRadius))
    .glassEffect(.regular, in: .rect(cornerRadius: Self.cornerRadius))
    .ignoresSafeArea()
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Zones for this window")
  }
}
