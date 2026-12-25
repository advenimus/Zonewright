import ZoneModel

/// What the editor says.
enum EditorText {
  static func zone(_ number: Int, name: String?) -> String {
    name.map { "Zone \(number), \($0)" } ?? "Zone \(number)"
  }

  static func zoneCount(_ count: Int) -> String {
    count == 1 ? "1 zone" : "\(count) zones"
  }

  static func message(for error: WindowZonesError) -> String {
    switch error {
    case .noWindows:
      "There is no window to use on this display. Open or show some windows, then try again."
    case .noDisplay: "That display is no longer connected."
    }
  }

  /// Where a zone is, for VoiceOver to read.
  static func place(of zone: Zone) -> String {
    let percent = { (value: Double) in (value * 100).rounded().formatted() + " percent" }
    let bounds = zone.bounds
    return "Left \(percent(bounds.x)), top \(percent(bounds.y)), width \(percent(bounds.width)), "
      + "height \(percent(bounds.height))"
  }

  static func shape(width: Double, height: Double) -> String {
    "\(width.formatted()) by \(height.formatted()) points"
  }

  static func title(of position: ZonePosition) -> String {
    switch position {
    case .full: "Whole Display"
    case .leftHalf: "Left Half"
    case .rightHalf: "Right Half"
    case .topHalf: "Top Half"
    case .bottomHalf: "Bottom Half"
    case .leftThird: "Left Third"
    case .middleThird: "Middle Third"
    case .rightThird: "Right Third"
    case .leftTwoThirds: "Left Two Thirds"
    case .rightTwoThirds: "Right Two Thirds"
    case .topLeftQuarter: "Top Left Quarter"
    case .topRightQuarter: "Top Right Quarter"
    case .bottomLeftQuarter: "Bottom Left Quarter"
    case .bottomRightQuarter: "Bottom Right Quarter"
    case .middle: "Middle"
    }
  }
}
