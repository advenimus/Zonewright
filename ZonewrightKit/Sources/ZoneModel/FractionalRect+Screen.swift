extension FractionalRect {
  /// Where a rectangle lies relative to a usable area. One that sticks out counts as moved inside,
  /// and made smaller where it is larger than the area.
  public init(of frame: ScreenRect, in area: ScreenRect) throws {
    let inside = ScreenRect(
      left: frame.x, top: frame.y, width: min(frame.width, area.width),
      height: min(frame.height, area.height)
    ).moved(inside: area)
    try self.init(
      x: (inside.x - area.x) / area.width, y: (inside.y - area.y) / area.height,
      width: inside.width / area.width, height: inside.height / area.height)
  }

  /// The rectangle on a display with the given usable area, in whole points.
  public func frame(in area: ScreenRect) -> ScreenRect {
    area.part(x: x...(x + width), y: y...(y + height))
  }
}
