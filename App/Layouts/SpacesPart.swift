import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// Which layout each Space uses. Left out when macOS does not let Spaces be read.
struct SpacesPart: View {
  let arranger: Arranger
  @Binding var failure: String?
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    if arranger.canReadSpaces {
      PagePart("Spaces", note: arranger.usesSpaceLayouts ? SpacesText.explanation : nil) {
        PageGroup {
          SwitchRow(row: .spaceLayouts, isOn: usesSpaceLayouts)
          if arranger.usesSpaceLayouts {
            ForEach(arranger.displays) {
              SpacesRow(arranger: arranger, display: $0, choose: choose)
            }
            SwitchRow(row: .layoutNames, isOn: showsLayoutNames)
          }
        }
      }
    }
  }

  private func choose(_ layout: LayoutID?, _ space: SpaceID, _ display: DisplayID) {
    Task {
      let outcome = await arranger.perform(.switchSpaceLayout(layout, space, display))
      failure = DisplaysText.failure(of: outcome)
    }
  }

  private var usesSpaceLayouts: Binding<Bool> {
    Binding(
      get: { arranger.usesSpaceLayouts },
      set: { isOn in
        withAnimation(reducesMotion ? nil : .easeOut(duration: 0.18)) {
          arranger.usesSpaceLayouts = isOn
        }
        Preferences().usesSpaceLayouts = isOn
      })
  }

  private var showsLayoutNames: Binding<Bool> {
    Binding(
      get: { arranger.showsLayoutNames },
      set: {
        arranger.showsLayoutNames = $0
        Preferences().showsLayoutNames = $0
      })
  }
}
