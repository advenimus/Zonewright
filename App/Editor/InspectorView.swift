import Library
import SwiftUI
import ZoneModel

/// The numbers and names of the selected zone, or of the layout, and the grid.
struct InspectorView: View {
  @Bindable var model: EditorModel

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        Group {
          if let zone = model.selectedZone, let number = model.selectedNumber {
            ZoneNumbers(model: model, layout: model.layout.id, zone: zone, number: number)
              .id(zone.id)
          } else {
            LayoutFacts(model: model, layout: model.layout)
              .id(model.layout.id)
          }
        }
        .disabled(!model.canEdit)
        PageGroup {
          InspectorRow("Snap to grid") {
            PageSwitch("Snap to grid", isOn: $model.settings.snapsToGrid)
          }
          gridRow("Columns", $model.settings.columns)
          gridRow("Rows", $model.settings.rows)
        }
      }
      .padding(.vertical, 10)
    }
    .scrollIndicators(.never)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Inspector")
  }

  private func gridRow(_ title: String, _ value: Binding<Int>) -> some View {
    InspectorRow(title) {
      NumberStepper(
        title: "Grid \(title.lowercased())", value: value, range: EditorSettings.gridRange)
    }
    .disabled(!model.settings.snapsToGrid)
  }
}

private struct InspectorRow<Control: View>: View {
  let title: String
  let control: Control
  @Environment(\.isEnabled) private var isEnabled

  init(_ title: String, @ViewBuilder control: () -> Control) {
    self.title = title
    self.control = control()
  }

  var body: some View {
    HStack(spacing: 8) {
      Text(title)
        .foregroundStyle(isEnabled ? .primary : .tertiary)
        .accessibilityHidden(true)
      Spacer(minLength: 0)
      control
    }
    .padding(.horizontal, PageRowSpace.side)
    .frame(minHeight: 38)
  }
}

private struct NumberStepper: View {
  /// For VoiceOver, as it is drawn elsewhere.
  let title: String
  @Binding var value: Int
  let range: ClosedRange<Int>

  var body: some View {
    HStack(spacing: 6) {
      Text(value, format: .number)
        .monospacedDigit()
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
      Stepper(title, value: $value, in: range)
        .labelsHidden()
        .accessibilityValue("\(value)")
    }
  }
}

extension View {
  /// The ground that shows a text can be typed over.
  fileprivate func inspectorField(width: CGFloat) -> some View {
    textFieldStyle(.plain)
      .multilineTextAlignment(.trailing)
      .padding(.horizontal, 7)
      .frame(width: width, height: 24)
      .background(PageGrey.raisedCard, in: .rect(cornerRadius: 6, style: .continuous))
  }
}

private struct ZoneNumbers: View {
  @Bindable var model: EditorModel
  let layout: LayoutID
  let zone: Zone
  let number: Int

  var body: some View {
    PageGroup {
      InspectorRow("Name") {
        CommittedTextField(title: "Zone name", value: zone.name ?? "", prompt: "None") {
          model.rename(zone.id, of: layout, to: $0)
        }
        .inspectorField(width: 140)
      }
      InspectorRow("Number") {
        NumberStepper(
          title: "Zone number", value: numberBinding, range: 1...max(model.layout.zones.count, 1))
      }
    }
    PageGroup {
      InspectorRow("Units") {
        Picker("Units", selection: $model.settings.unit) {
          ForEach(MeasureUnit.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
      }
      // A field of its own for each scale, so that what was typed is not read in another.
      ForEach(measureFields, id: \.self) { field in
        let measure = field.measure
        InspectorRow(measure.title) {
          CommittedTextField(
            title: "\(measure.title) in \(model.settings.unit.title.lowercased())",
            value: text(of: measure)
          ) {
            model.set(measure, to: $0, counting: field.scale, in: zone.id, of: layout)
          }
          .monospacedDigit()
          .inspectorField(width: 76)
        }
      }
      InspectorRow("Place in") {
        Menu("Choose") {
          ForEach(ZonePosition.allCases, id: \.self) { position in
            Button(EditorText.title(of: position)) { model.place(at: position) }
          }
        }
        .fixedSize()
        .accessibilityLabel("Place in")
      }
    }
  }

  private var measureFields: [MeasureField] {
    ZoneMeasure.allCases.map { MeasureField(measure: $0, scale: model.measureScale) }
  }

  private var numberBinding: Binding<Int> {
    Binding(get: { number }, set: { model.renumber(to: $0) })
  }

  private func text(of measure: ZoneMeasure) -> String {
    model.value(of: measure, in: zone.id, of: layout).formatted(model.settings.unit.format)
  }
}

private struct MeasureField: Hashable {
  let measure: ZoneMeasure
  let scale: MeasureScale
}

private struct LayoutFacts: View {
  let model: EditorModel
  /// Given, not read from the model: a field that is going away must still name the layout its text
  /// is of.
  let layout: ZoneModel.Layout

  var body: some View {
    PageGroup {
      InspectorRow("Name") {
        CommittedTextField(title: "Layout name", value: layout.name) {
          model.renameLayout(layout.id, to: $0)
        }
        .inspectorField(width: 160)
      }
      InspectorRow("Zones") {
        Text(layout.zones.count, format: .number)
          .foregroundStyle(.secondary)
          .accessibilityLabel(EditorText.zoneCount(layout.zones.count))
      }
      VStack(alignment: .leading, spacing: 0) {
        InspectorRow("Fill empty zones") {
          PageSwitch("Fill empty zones", isOn: fillsEmptyZones)
        }
        Text("A new window goes into the first empty zone.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.horizontal, PageRowSpace.side)
          .padding(.bottom, 10)
      }
    }
    HStack {
      Button("Duplicate") { model.duplicateLayout(layout.id) }
        .accessibilityLabel("Duplicate layout")
      Button("Delete…", role: .destructive) { model.deleting = layout }
        .disabled(!model.canDeleteLayouts)
        .accessibilityLabel("Delete layout")
    }
  }

  private var fillsEmptyZones: Binding<Bool> {
    Binding(
      get: { model.library.fillsEmptyZones(layout.id) },
      set: { model.setFillsEmptyZones($0, for: layout.id) })
  }
}
