import DesktopKit
import ZoneModel

/// How small windows get, learned from what they took when they were asked to get smaller. macOS does
/// not say it.
struct SmallestSizes {
  private var lengths: [DividerAxis: [WindowID: Double]] = [:]

  /// The smallest widths for vertical dividers, or heights for horizontal ones.
  func lengths(across axis: DividerAxis) -> [WindowID: Double] { lengths[axis] ?? [:] }

  /// The window has settled at `frame` after it was asked to take `asked`.
  mutating func learn(from frame: ScreenRect, of window: WindowID, askedFor asked: ScreenRect) {
    for axis in DividerAxis.allCases {
      let length = frame.length(across: axis)
      if length >= asked.length(across: axis) + 1 {
        lengths[axis, default: [:]][window] = length
      } else if let known = lengths[axis]?[window], length <= known - 1 {
        // It gets smaller than was thought, and maybe smaller still.
        lengths[axis]?[window] = nil
      }
    }
  }

  var windows: Set<WindowID> { Set(lengths.values.flatMap(\.keys)) }

  mutating func forget(_ window: WindowID) {
    for axis in DividerAxis.allCases { lengths[axis]?[window] = nil }
  }
}
