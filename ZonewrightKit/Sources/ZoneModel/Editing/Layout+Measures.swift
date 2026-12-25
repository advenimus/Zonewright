import Foundation

/// One of the numbers that say where a zone is.
public enum ZoneMeasure: CaseIterable, Sendable {
  case left
  case top
  case width
  case height

  public var isSideways: Bool { self == .left || self == .width }
}

/// What those numbers count: hundredths of the display, or its points.
public enum MeasureUnit: String, CaseIterable, Sendable {
  case percent
  case points

  /// How a field shows a number of this unit.
  public var format: FloatingPointFormatStyle<Double> {
    .number.precision(.fractionLength(0...(self == .percent ? 1 : 0)))
  }

  /// Whether `number` says no more than `value` does: it is the value, or what a field shows for it.
  /// A field hands that back when it loses the keyboard, which must change nothing.
  fileprivate func shows(_ value: Double, as number: Double) -> Bool {
    let shown = try? Double(value.formatted(format), format: format)
    return [value, shown].compactMap { $0 }.contains { abs($0 - number) < Span.tolerance }
  }
}

extension Layout {
  /// Of a display with the given usable area. Zero when there is no such zone.
  public func value(
    of measure: ZoneMeasure, ofZone id: ZoneID, in unit: MeasureUnit, on area: ScreenRect
  ) -> Double {
    guard let zone = zones.first(where: { $0.id == id }) else { return 0 }
    switch unit {
    case .percent:
      let bounds = zone.bounds
      let fraction =
        switch measure {
        case .left: bounds.x
        case .top: bounds.y
        case .width: bounds.width
        case .height: bounds.height
        }
      return fraction * 100
    case .points:
      let frame = zone.frame(in: area)
      return switch measure {
      case .left: frame.x
      case .top: frame.y
      case .width: frame.width
      case .height: frame.height
      }
    }
  }

  /// Sets a typed number exactly, without snapping. A new place keeps the size, and a new size keeps
  /// the place.
  public func settingZone(
    _ id: ZoneID, _ measure: ZoneMeasure, to value: Double, in unit: MeasureUnit,
    on area: ScreenRect, rules: EditRules
  ) -> Layout {
    let old = self.value(of: measure, ofZone: id, in: unit, on: area)
    guard value.isFinite, !unit.shows(old, as: value) else { return self }
    let span = measure.isSideways ? area.width : area.height
    let change = (value - old) / (unit == .percent ? 100 : span)
    let offset = FractionalOffset(
      x: measure.isSideways ? change : 0, y: measure.isSideways ? 0 : change)
    let free = rules.withoutSnapping
    return switch measure {
    case .left, .top: movingZone(id, by: offset, rules: free)
    case .width: resizingZone(id, .right, by: offset, rules: free)
    case .height: resizingZone(id, .bottom, by: offset, rules: free)
    }
  }
}
