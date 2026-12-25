extension Layout {
  /// The part of each zone to print its number in the middle of, on a canvas. It is the whole zone,
  /// unless a zone on top or another number is in the way. `side` says how wide a number is in a
  /// given part, or zero where none can be read.
  public func numberAreas(
    on canvas: ScreenRect, selected: ZoneID?, side: @escaping (ScreenRect) -> Double
  ) -> [ZoneID: ScreenRect] {
    var areas: [ZoneID: ScreenRect] = [:]
    var covers: [ScreenRect] = []
    var numbers: [ScreenRect] = []
    // From the front, so that the numbers of the zones in full view stay where they are.
    for zone in stacked(selected: selected).reversed() {
      let frame = zone.frame(in: canvas)
      let number = { (part: ScreenRect) in part.middleSquare(side(part)) }
      let isClear = { (part: ScreenRect) in !numbers.contains { $0.overlaps(number(part)) } }
      let area: ScreenRect
      if isClear(frame), !covers.contains(where: { $0.overlaps(number(frame)) }) {
        area = frame
      } else {
        let inView = covers.reduce([frame]) { parts, cover in parts.without(cover) }
        // A zone with no room in view prints on the zones over it, clear of their numbers.
        area =
          inView.filter { side($0) > 0 && isClear($0) }.roomiest(side)
          ?? (frame.halves + frame.ninths).first { side($0) > 0 && isClear($0) } ?? frame
      }
      areas[zone.id] = area
      numbers.append(number(area))
      covers.append(frame)
    }
    return areas
  }
}

extension ScreenRect {
  fileprivate func middleSquare(_ side: Double) -> ScreenRect {
    ScreenRect(
      left: x + (width - side) / 2, top: y + (height - side) / 2, width: side, height: side)
  }

  /// Touching is not overlapping.
  fileprivate func overlaps(_ other: ScreenRect) -> Bool {
    x < other.right && other.x < right && y < other.bottom && other.y < bottom
  }

  fileprivate func holds(_ other: ScreenRect) -> Bool {
    x <= other.x && other.right <= right && y <= other.y && other.bottom <= bottom
  }

  /// The largest rectangles left of this one beside another: to its left and right over the whole
  /// height, and above and below it over the whole width.
  fileprivate func without(_ cover: ScreenRect) -> [ScreenRect] {
    guard overlaps(cover) else { return [self] }
    let parts = [
      ScreenRect(left: x, top: y, width: cover.x - x, height: height),
      ScreenRect(left: cover.right, top: y, width: right - cover.right, height: height),
      ScreenRect(left: x, top: y, width: width, height: cover.y - y),
      ScreenRect(left: x, top: cover.bottom, width: width, height: bottom - cover.bottom),
    ]
    return parts.filter { $0.width > 0 && $0.height > 0 }
  }

  /// The top, bottom, left and right halves.
  fileprivate var halves: [ScreenRect] {
    let (half, high) = (width / 2, height / 2)
    return [
      ScreenRect(left: x, top: y, width: width, height: high),
      ScreenRect(left: x, top: y + high, width: width, height: high),
      ScreenRect(left: x, top: y, width: half, height: height),
      ScreenRect(left: x + half, top: y, width: half, height: height),
    ]
  }

  /// The nine parts of a grid of three by three: the top row, the bottom and then the middle one,
  /// each from its middle outward.
  fileprivate var ninths: [ScreenRect] {
    let (third, high) = (width / 3, height / 3)
    return [0.0, 2, 1].flatMap { row in
      [1.0, 0, 2].map { column in
        ScreenRect(left: x + column * third, top: y + row * high, width: third, height: high)
      }
    }
  }
}

extension [ScreenRect] {
  /// Without the parts that lie inside another, which only slow down the next cut.
  fileprivate func without(_ cover: ScreenRect) -> [ScreenRect] {
    flatMap { $0.without(cover) }.reduce(into: []) { kept, part in
      guard !kept.contains(where: { $0.holds(part) }) else { return }
      kept.removeAll { part.holds($0) }
      kept.append(part)
    }
  }

  /// The one with room for the widest number, then the largest. The first of equals.
  fileprivate func roomiest(_ side: @escaping (ScreenRect) -> Double) -> ScreenRect? {
    let room = { (part: ScreenRect) in (side(part), part.width * part.height) }
    return reduce(nil) { best, part in
      guard let best else { return part }
      return room(part) > room(best) ? part : best
    }
  }
}
