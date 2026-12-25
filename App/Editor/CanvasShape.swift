import DesktopKit
import ZoneModel

/// What gives the canvas its shape: a connected display, or a common screen shape.
enum CanvasChoice: Hashable {
  case display(DisplayID)
  case common(CommonShape)
}

/// The points each stands for are those of a usual screen of that shape.
enum CommonShape: CaseIterable {
  case sixteenByTen
  case sixteenByNine
  case twentyOneByNine
  case thirtyTwoByNine

  var title: String {
    switch self {
    case .sixteenByTen: "16:10"
    case .sixteenByNine: "16:9"
    case .twentyOneByNine: "21:9"
    case .thirtyTwoByNine: "32:9"
    }
  }

  var size: (width: Double, height: Double) {
    switch self {
    case .sixteenByTen: (1920, 1200)
    case .sixteenByNine: (1920, 1080)
    case .twentyOneByNine: (3440, 1440)
    case .thirtyTwoByNine: (5120, 1440)
    }
  }
}

/// The area the canvas stands for, in points, and the display it is, if it is one.
struct CanvasShape: Equatable {
  let width: Double
  let height: Double
  let display: Display?

  /// The chosen display or shape. A display that is gone, or no choice, means the first display.
  init(_ choice: CanvasChoice?, among displays: [Display]) {
    if case .common(let shape) = choice {
      (width, height) = shape.size
      display = nil
      return
    }
    let chosen = displays.first { choice == .display($0.id) } ?? displays.first
    let fallback = CommonShape.sixteenByTen.size
    width = chosen?.usableArea.width ?? fallback.width
    height = chosen?.usableArea.height ?? fallback.height
    display = chosen
  }

  /// From its top-left corner, to measure zones on it.
  var area: ScreenRect {
    do {
      return try ScreenRect(x: 0, y: 0, width: width, height: height)
    } catch {
      preconditionFailure("A display or screen shape has no size: \(error)")
    }
  }
}
