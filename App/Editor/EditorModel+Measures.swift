import Foundation
import ZoneModel

extension ZoneMeasure {
  var title: String {
    switch self {
    case .left: "Left"
    case .top: "Top"
    case .width: "Width"
    case .height: "Height"
    }
  }
}

extension MeasureUnit {
  var title: String {
    switch self {
    case .percent: "Percent"
    case .points: "Points"
    }
  }
}

/// What a number typed for a zone counts: the unit, and the display that points are of.
struct MeasureScale: Hashable {
  let unit: MeasureUnit
  let area: ScreenRect
}

extension EditorModel {
  var measureScale: MeasureScale { MeasureScale(unit: settings.unit, area: canvas.area) }

  /// In the chosen unit, of the display the canvas stands for. The layout need not be the one on the
  /// canvas any more.
  func value(of measure: ZoneMeasure, in id: ZoneID, of layout: LayoutID) -> Double {
    let layout =
      layout == self.layout.id ? shown : library.layouts.first { $0.id == layout } ?? shown
    return layout.value(of: measure, ofZone: id, in: settings.unit, on: canvas.area)
  }

  /// Sets what was typed for the zone given, which need not be the selected one any more, nor the
  /// scale the chosen one.
  func set(
    _ measure: ZoneMeasure, to text: String, counting scale: MeasureScale, in id: ZoneID,
    of layout: LayoutID
  ) {
    let (unit, area, rules) = (scale.unit, scale.area, rules)
    let typed = text.trimmingCharacters(in: .whitespaces)
    // What is no number is not taken, and the field shows the zone's own again.
    guard let value = try? Double(typed, format: unit.format) else { return }
    change(layout) { $0.settingZone(id, measure, to: value, in: unit, on: area, rules: rules) }
  }
}
