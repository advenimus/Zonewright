import DesktopKit
import Library

enum SnappingText {
  /// Says what macOS does as well, for the switches that are on.
  static func explanation(of switches: Set<TilingSwitch>) -> String {
    let places = [
      switches.contains(.sideEdges) ? "at the sides of the screen" : nil,
      switches.contains(.topEdge) ? "at the menu bar" : nil,
      switches.contains(.optionKey) ? "while you hold Option" : nil,
    ].compactMap(\.self)
    return "Its window tiling is on \(places.formatted(.list(type: .and))). "
      + "A window could end up in the wrong place."
  }

  static let tilingStaysOn =
    "macOS kept its window tiling on. You can turn it off in System Settings, under Desktop & Dock."
}

extension DragKey {
  var title: String {
    switch self {
    case .shift: "Shift"
    case .control: "Control"
    case .option: "Option"
    case .command: "Command"
    case .function: "Fn"
    }
  }

  /// As a keyboard prints it.
  var symbol: String {
    switch self {
    case .shift: "\u{21E7}"
    case .control: "\u{2303}"
    case .option: "\u{2325}"
    case .command: "\u{2318}"
    case .function: "Fn"
    }
  }
}
