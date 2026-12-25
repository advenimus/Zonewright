import Library
import SwiftUI

/// A setting in a `PageGroup`: its title, a line of help when it needs one, and its control. The
/// search finds it.
struct PageRow<Control: View>: View {
  let row: SettingRow
  var note: String?
  @ViewBuilder let control: Control

  var body: some View {
    HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 2) {
        Text(row.title)
        if let note {
          Text(note)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
      }
      .accessibilityElement(children: .combine)
      Spacer(minLength: 8)
      control
    }
    .padding(.horizontal, PageRowSpace.side)
    .padding(.vertical, PageRowSpace.above)
    .frame(minHeight: PageRowSpace.lowest)
    .settingsRow(row, on: PageShape.card)
  }
}

struct SwitchRow: View {
  let row: SettingRow
  var note: String?
  @Binding var isOn: Bool

  var body: some View {
    PageRow(row: row, note: note) { PageSwitch(row.title, isOn: $isOn) }
  }
}

/// The switch of the pages. Its title is for VoiceOver, as it is drawn elsewhere.
struct PageSwitch: View {
  let title: String
  @Binding var isOn: Bool

  init(_ title: String, isOn: Binding<Bool>) {
    self.title = title
    _isOn = isOn
  }

  var body: some View {
    Toggle(title, isOn: $isOn)
      .labelsHidden()
      .toggleStyle(.switch)
      .controlSize(.small)
      .tint(.zoneAccent)
  }
}

struct SliderRow: View {
  let row: SettingRow
  var note: String?
  @Binding var value: Double
  let range: ClosedRange<Double>
  let step: Double
  /// The value in words, such as "0.5 s".
  let text: String

  var body: some View {
    PageRow(row: row, note: note) {
      SteppedSlider(title: row.title, value: $value, range: range, step: step, text: text)
        .frame(width: 170)
      Text(text)
        .font(.callout.monospacedDigit())
        .foregroundStyle(.secondary)
        .frame(width: 44, alignment: .trailing)
        .accessibilityHidden(true)
    }
  }
}

/// A slider that moves in steps, without the marks macOS draws for each of them.
struct SteppedSlider: View {
  /// For VoiceOver, as it is drawn elsewhere.
  let title: String
  @Binding var value: Double
  let range: ClosedRange<Double>
  let step: Double
  let text: String
  /// Hears when the knob is taken hold of and let go.
  var onEditingChanged: (Bool) -> Void = { _ in }

  var body: some View {
    Slider(value: inSteps, in: range) {
      Text(title)
    } onEditingChanged: {
      onEditingChanged($0)
    }
    .labelsHidden()
    .controlSize(.small)
    .tint(.zoneAccent)
    .accessibilityValue(text)
  }

  private var inSteps: Binding<Double> {
    Binding {
      value
    } set: {
      value = ($0 / step).rounded() * step
    }
  }
}
