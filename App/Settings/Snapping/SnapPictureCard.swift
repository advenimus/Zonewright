import Arranging
import Library
import SwiftUI
import ZoneModel

/// The live picture, with the sliders for what can be seen in it.
struct SnapPictureCard: View {
  private static let pictureHeight = 214.0
  private static let roomNote = "Used each time a window is placed."

  @Bindable var arranger: Arranger

  @State private var demo = SnapDemo()

  var body: some View {
    VStack(spacing: 0) {
      LivePicture(arranger: arranger, demo: $demo)
        .frame(height: Self.pictureHeight)
      HStack(alignment: .top, spacing: 28) {
        SnapSlider(
          row: .opacity, value: $arranger.snapSettings.highlightOpacity,
          range: SnapSettings.opacityRange, step: 0.01,
          text: arranger.snapSettings.highlightOpacity.formatted(
            .percent.precision(.fractionLength(0))))
        SnapSlider(
          row: .gap, value: gap, range: Spacing.range, step: 1,
          text: points(arranger.snapSettings.spacing.gap),
          onEditingChanged: { demo.holdRoomSlider($0) }
        )
        .help(Self.roomNote)
        SnapSlider(
          row: .margin, value: margin, range: Spacing.range, step: 1,
          text: points(arranger.snapSettings.spacing.margin),
          onEditingChanged: { demo.holdRoomSlider($0) }
        )
        .help(Self.roomNote)
      }
      .padding(.horizontal, 18)
      .padding(.vertical, 14)
    }
    .background(PageGrey.card)
    .clipShape(PageShape.card)
  }

  private var gap: Binding<Double> {
    Binding {
      arranger.snapSettings.spacing.gap
    } set: {
      arranger.snapSettings.spacing = Spacing(
        gap: $0, margin: arranger.snapSettings.spacing.margin)
    }
  }

  private var margin: Binding<Double> {
    Binding {
      arranger.snapSettings.spacing.margin
    } set: {
      arranger.snapSettings.spacing = Spacing(gap: arranger.snapSettings.spacing.gap, margin: $0)
    }
  }

  private func points(_ value: Double) -> String { "\(Int(value)) pt" }
}

private struct SnapSlider: View {
  let row: SettingRow
  @Binding var value: Double
  let range: ClosedRange<Double>
  let step: Double
  let text: String
  var onEditingChanged: (Bool) -> Void = { _ in }

  var body: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack {
        Text(row.title)
        Spacer(minLength: 4)
        Text(text).monospacedDigit().foregroundStyle(.secondary)
      }
      .font(.callout)
      .lineLimit(1)
      // The slider says both.
      .accessibilityHidden(true)
      SteppedSlider(
        title: row.title, value: $value, range: range, step: step, text: text,
        onEditingChanged: onEditingChanged)
    }
    .settingsRow(row)
  }
}
