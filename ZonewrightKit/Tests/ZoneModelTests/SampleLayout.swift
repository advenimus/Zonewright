import Testing
import ZoneModel

/// Layouts for the zone actions, on a usable area of 1500 by 900 points at (0, 30) unless another is
/// given. Each zone is x, y, width and height as fractions.
enum SampleLayout: String {
  case oneZone
  /// 500 points each.
  case threeColumns
  /// Two by two, 750 by 450 points each, numbered in reading order.
  case grid
  /// 500 and 1000 points wide above, 600 and 900 below.
  case unevenRows
  /// A tall zone on the left, and two beside it.
  case mainAndStack
  /// Top left, 500 by 450, and bottom right, 1000 by 450.
  case diagonal
  /// 1000 points from the left, 600 in the middle, and 1000 from the right.
  case overlapping
  /// Three columns, and a fourth zone over all of them.
  case columnsAndAll
  /// Four columns of 375 points, and a fifth zone over all of them.
  case fourColumnsAndAll
  /// A zone over everything, and a small one in its middle.
  case nested

  private var zones: [[Double]] {
    let third = 1.0 / 3
    let columns = [[0, 0, third, 1], [third, 0, third, 1], [2 * third, 0, third, 1]]
    return switch self {
    case .oneZone: [[0, 0, 1, 1]]
    case .threeColumns: columns
    case .grid:
      [[0, 0, 0.5, 0.5], [0.5, 0, 0.5, 0.5], [0, 0.5, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]]
    case .unevenRows:
      [
        [0, 0, third, 0.5], [third, 0, 2 * third, 0.5], [0, 0.5, 0.4, 0.5], [0.4, 0.5, 0.6, 0.5],
      ]
    case .mainAndStack: [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]]
    case .diagonal: [[0, 0, third, 0.5], [third, 0.5, 2 * third, 0.5]]
    case .overlapping: [[0, 0, 2 * third, 1], [0.3, 0, 0.4, 1], [third, 0, 2 * third, 1]]
    case .columnsAndAll: columns + [[0, 0, 1, 1]]
    case .fourColumnsAndAll:
      [0, 0.25, 0.5, 0.75].map { [$0, 0, 0.25, 1] } + [[0, 0, 1, 1]]
    case .nested: [[0, 0, 1, 1], [0.4, 0.4, 0.2, 0.2]]
    }
  }

  func area(on usableArea: [Double] = [0, 30, 1500, 900]) throws -> ZonedArea {
    ZonedArea(
      zones: try zones.map {
        Zone(bounds: try FractionalRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]))
      },
      usableArea: try ScreenRect(usableArea))
  }
}

extension ZonedArea {
  /// The frame of the zone with a number, counted from 1. The zone frame tests check frames.
  func frame(_ number: Int) throws -> ScreenRect {
    try #require(zones.indices.contains(number - 1))
    return area.frame(of: zones[number - 1])
  }
}

extension ScreenRect {
  init(_ values: [Double]) throws {
    try self.init(x: values[0], y: values[1], width: values[2], height: values[3])
  }
}
