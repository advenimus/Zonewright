import Testing
import ZoneModel

/// A layout with a zone for each rectangle, given as x, y, width and height.
func sample(_ rects: (Double, Double, Double, Double)...) throws -> ZoneModel.Layout {
  let zones = try rects.map { x, y, width, height in
    Zone(bounds: try FractionalRect(x: x, y: y, width: width, height: height))
  }
  return try ZoneModel.Layout(name: "Sample", zones: zones)
}

/// Each zone's rectangle in points on a display of the given size.
func frames(
  _ layout: ZoneModel.Layout, _ width: Double = 1000, _ height: Double = 1000
) throws -> [ScreenRect] {
  let area = try ScreenRect(x: 0, y: 0, width: width, height: height)
  return layout.zones.map { $0.frame(in: area) }
}

func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) throws -> ScreenRect {
  try ScreenRect(x: x, y: y, width: width, height: height)
}
