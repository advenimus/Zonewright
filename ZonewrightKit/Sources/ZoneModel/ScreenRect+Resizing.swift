/// Positions worked out from a window's own frame. Each result is in whole points, no larger than the
/// display's usable area, and inside it.
extension ScreenRect {
  /// The same size in the middle of an area.
  public func centered(in area: ScreenRect) -> ScreenRect {
    let width = min(width, area.width)
    let height = min(height, area.height)
    return ScreenRect(
      left: area.x + (area.width - width) / 2, top: area.y + (area.height - height) / 2,
      width: width, height: height
    ).inWholePoints(inside: area)
  }

  /// As tall as the area, and as wide as before.
  public func maximizedHeight(in area: ScreenRect) -> ScreenRect {
    ScreenRect(left: x, top: area.y, width: width, height: area.height).inWholePoints(inside: area)
  }

  /// As wide as the area, and as tall as before.
  public func maximizedWidth(in area: ScreenRect) -> ScreenRect {
    ScreenRect(left: area.x, top: y, width: area.width, height: height).inWholePoints(inside: area)
  }

  /// A step larger around the same middle.
  public func larger(in area: ScreenRect) -> ScreenRect {
    resized(
      width: width + 2 * Self.sideStep(of: area.width),
      height: height + 2 * Self.sideStep(of: area.height), in: area)
  }

  /// A step smaller around the same middle. It stops at a quarter of the display each way, and a
  /// window already under that keeps its size.
  public func smaller(in area: ScreenRect) -> ScreenRect {
    let smallestShare = 0.25
    return resized(
      width: max(
        width - 2 * Self.sideStep(of: area.width), min(width, area.width * smallestShare)),
      height: max(
        height - 2 * Self.sideStep(of: area.height), min(height, area.height * smallestShare)),
      in: area)
  }

  /// The size of another rectangle around the same middle.
  public func resized(toSizeOf other: ScreenRect, in area: ScreenRect) -> ScreenRect {
    resized(width: other.width, height: other.height, in: area)
  }

  /// How far each side moves, so that a step changes the size by a tenth of the display. It is in
  /// whole points, so that a step the other way puts the window back exactly.
  private static func sideStep(of length: Double) -> Double {
    wholePoint(length / 20)
  }

  private func resized(width: Double, height: Double, in area: ScreenRect) -> ScreenRect {
    ScreenRect(
      left: x + (self.width - width) / 2, top: y + (self.height - height) / 2,
      width: width, height: height
    ).inWholePoints(inside: area)
  }

  /// The same place and size, relative to another display's usable area.
  public func carried(from source: ScreenRect, to destination: ScreenRect) -> ScreenRect {
    destination.part(
      x: (x - source.x) / source.width...(right - source.x) / source.width,
      y: (y - source.y) / source.height...(bottom - source.y) / source.height
    ).inWholePoints(inside: destination)
  }

  private func inWholePoints(inside area: ScreenRect) -> ScreenRect {
    ScreenRect(
      left: wholePoint(x), top: wholePoint(y),
      width: max(wholePoint(min(width, area.width)), 1),
      height: max(wholePoint(min(height, area.height)), 1)
    ).moved(inside: area)
  }
}
