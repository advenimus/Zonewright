import Arranging
import DesktopKit
import SwiftUI

/// The displays, side by side and to one scale. The rest of the panel is about the picked one.
struct PanelDisplays: View {
  /// With more displays than this there is no room for a name beside its picture.
  private static let mostWithNameBeside = 2

  let model: PanelModel

  var body: some View {
    let displays = model.arranger.displays.leftToRight
    let isNameBeside = displays.count <= Self.mostWithNameBeside
    let scale = scale(for: displays, isNameBeside: isNameBeside)
    HStack(spacing: 4) {
      ForEach(displays) { display in
        let layout = model.arranger.layoutOutsideFullScreen(on: display)
        let isPicked = display.id == model.display?.id
        PanelSpotButton(
          model: model, spot: .display(display.id), name: "\(display.name), \(layout.name)",
          cornerRadius: 9, isChosen: isPicked
        ) {
          let arrangement =
            isNameBeside
            ? AnyLayout(HStackLayout(spacing: 10)) : AnyLayout(VStackLayout(spacing: 5))
          arrangement {
            LayoutPicture(zones: layout.zones, lit: isPicked ? .all : .none)
              .frame(
                width: (display.usableArea.width * scale).rounded(),
                height: (display.usableArea.height * scale).rounded())
            Text(display.name)
              .font(.callout)
              .fontWeight(isPicked ? .semibold : .regular)
              .lineLimit(1)
            if isNameBeside { Spacer(minLength: 0) }
          }
          .padding(.horizontal, isNameBeside ? 10 : 6)
          .padding(.vertical, 5)
          .frame(maxWidth: .infinity, minHeight: 36)
        }
        .help(display.name)
      }
    }
    .padding(3)
    .background(PageGrey.card, in: PageShape.card)
  }

  /// Points of the picture for one of the display, so that the largest one fits.
  private func scale(for displays: [Display], isNameBeside: Bool) -> Double {
    let width = displays.map(\.usableArea.width).max() ?? 1
    let height = displays.map(\.usableArea.height).max() ?? 1
    let room = isNameBeside ? 52 : PanelView.width / Double(displays.count) - 24
    return min(room / width, 26 / height)
  }
}
