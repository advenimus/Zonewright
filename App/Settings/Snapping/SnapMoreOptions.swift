import Arranging
import Library
import SwiftUI

/// What few people change about snapping.
struct SnapMoreOptions: View {
  private static let delayStep = 0.1
  private static let dividerNote =
    "Rest the pointer on the line between two snapped windows, then drag to resize both."

  @Bindable var arranger: Arranger

  var body: some View {
    MoreOptions(on: .snapping) {
      PageGroup {
        SwitchRow(
          row: .restoreSize, note: "A snapped window gets back the size it had before.",
          isOn: $arranger.snapSettings.restoresSize)
        SwitchRow(
          row: .dividers, note: Self.dividerNote, isOn: $arranger.snapSettings.showsDividers)
        SwitchRow(
          row: .ticks, note: "Feel a tick each time the window would land somewhere else.",
          isOn: $arranger.snapSettings.ticks)
        SwitchRow(row: .holdPreview, note: holdNote, isOn: $arranger.holdPreview.isOn)
        if arranger.holdPreview.isOn {
          SliderRow(
            row: .holdDelay, value: $arranger.holdPreview.delay, range: HoldPreview.delayRange,
            step: Self.delayStep, text: "\(seconds) s")
        }
      }
    }
  }

  private var holdNote: String {
    """
    Hold \(arranger.snapSettings.snapKey.title) on its own to see the zones of the display under the \
    pointer. Any key or click hides them.
    """
  }

  private var seconds: String {
    arranger.holdPreview.delay.formatted(.number.precision(.fractionLength(1)))
  }
}
