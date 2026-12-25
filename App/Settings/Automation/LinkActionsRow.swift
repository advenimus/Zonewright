import Arranging
import Library
import SwiftUI

/// Whether a link may run an action.
struct LinkActionsRow: View {
  let arranger: Arranger

  var body: some View {
    SwitchRow(row: .linkActions, note: LinkText.explanation, isOn: runsLinkActions)
  }

  private var runsLinkActions: Binding<Bool> {
    Binding(
      get: { arranger.runsLinkActions },
      set: {
        arranger.runsLinkActions = $0
        Preferences().runsLinkActions = $0
      })
  }
}
