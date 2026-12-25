import Arranging
import Library
import SwiftUI

/// Turns Focus Mode on and off, and sets how much it dims, which is shown.
struct FocusModePart: View {
  private static let strengthStep = 0.05

  @Bindable var arranger: Arranger

  var body: some View {
    PageGroup {
      SwitchRow(
        row: .focusMode, note: "Dims everything but the window you are using.",
        isOn: $arranger.focusMode.isOn)
      PageRow(row: .dimming) {
        DimmingPicture(strength: arranger.focusMode.strength)
          .frame(width: 84, height: 28)
        SteppedSlider(
          title: SettingRow.dimming.title, value: $arranger.focusMode.strength,
          range: FocusMode.strengthRange, step: Self.strengthStep, text: percent
        )
        .frame(width: 170)
        Text(percent)
          .font(.callout.monospacedDigit())
          .foregroundStyle(.secondary)
          .frame(width: 44, alignment: .trailing)
          .accessibilityHidden(true)
      }
    }
  }

  private var percent: String {
    arranger.focusMode.strength.formatted(.percent.precision(.fractionLength(0)))
  }
}

/// A window in use beside one that is dimmed.
private struct DimmingPicture: View {
  private static let window = CGSize(width: 30, height: 18)

  let strength: Double

  var body: some View {
    ZStack {
      DrawnWallpaper()
      window.offset(x: -20, y: 2)
      Rectangle().fill(.black.opacity(strength))
      window.offset(x: 14)
    }
    .clipped()
    .accessibilityHidden(true)
  }

  private var window: some View {
    Rectangle().fill(Color(white: 0.95))
      .frame(width: Self.window.width, height: Self.window.height)
  }
}
