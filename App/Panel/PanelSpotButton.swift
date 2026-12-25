import Arranging
import SwiftUI

/// Something in the panel that can be pressed: raised under the pointer, with a ring where the arrow
/// keys are.
struct PanelSpotButton<Label: View>: View {
  let model: PanelModel
  let spot: PanelSpot
  let name: String
  var cornerRadius = 11.0
  var isChosen = false
  /// Its ground at rest.
  var ground = PageGrey.clear
  @ViewBuilder let label: Label

  var body: some View {
    let isPointed = model.panel?.spot == spot
    Button {
      model.press(spot)
    } label: {
      label
        .background(isPointed || isChosen ? .raisedCard : ground, in: shape)
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .opacity(model.arranger.obstacle(to: spot) == nil ? 1 : 0.4)
    .panelSpot(spot, of: model, shape: shape)
    .accessibilityLabel(name)
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
  }
}

extension View {
  /// Lets the pointer and the arrow keys find this.
  func panelSpot(
    _ spot: PanelSpot, of model: PanelModel, shape: RoundedRectangle
  ) -> some View {
    let isRinged = model.panel?.spot == spot && model.panel?.isSpotFromKeys == true
    return
      overlay {
        shape.inset(by: -3)
          .stroke(Color.zoneAccent, lineWidth: 2.5)
          .opacity(isRinged ? 1 : 0)
          .allowsHitTesting(false)
      }
      // Each move counts, so that the pointer takes the choice back from the arrow keys.
      .onContinuousHover { phase in
        if case .active = phase {
          model.point(at: spot, isInside: true)
        } else {
          model.point(at: spot, isInside: false)
        }
      }
      .id(spot)
  }
}
