extension Divider {
  /// Every place where a handle may be when only some of these rectangles are there. Never misses one,
  /// but may reach past the ends of a line, as a handle runs over the gaps between windows.
  public static func possibleHandles(
    among rects: [ID: ScreenRect], thickness: Double
  ) -> [ScreenRect] {
    all(among: rects).flatMap { divider in
      divider.meetings.map { meeting in
        ScreenRect(
          across: meeting.gap.middle(thickness),
          along: meeting.stretch.widened(by: widestDividerGap), of: divider.axis)
      }
    }
  }

  /// The part of the line to take hold of at a point: as far as both sides reach, without what other
  /// windows cover. Nil when the point is not on it. Where several rectangles of one side overlap and
  /// end apart, the line is at the one that comes first in `frontToBack`.
  public func handle(
    at point: ScreenPoint, thickness: Double, frontToBack: [ID] = [], covers: [ScreenRect] = []
  ) -> ScreenRect? {
    let position = point.position(along: axis)
    let meetings = meetings
    guard
      let run = meetings.map(\.stretch).joined(over: widestDividerGap)
        .first(where: { $0.contains(position) }),
      let nearest = meetings.nearest(to: position, frontToBack: frontToBack)
    else { return nil }
    let across = nearest.gap.middle(thickness)
    let cuts = covers.filter { $0.extent(across: axis).reaches(into: across) }
    return run.cut(by: cuts.map { $0.extent(along: axis) })
      .map { ScreenRect(across: across, along: $0, of: axis) }
      .first { $0.contains(point) }
  }
}

extension Collection {
  /// The meeting nearest to a position along the line. Of those equally near, the one whose rear
  /// rectangle is farthest in front, then the one whose other rectangle is.
  fileprivate func nearest<ID>(
    to position: Double, frontToBack: [ID]
  ) -> Meeting<ID>? where Element == Meeting<ID> {
    let depths = Dictionary(
      frontToBack.enumerated().map { ($1, $0) }, uniquingKeysWith: Swift.min)
    let order = { (meeting: Meeting<ID>) in
      let before = depths[meeting.before] ?? .max
      let after = depths[meeting.after] ?? .max
      return (meeting.distance(to: position), Swift.max(before, after), Swift.min(before, after))
    }
    return self.min { order($0) < order($1) }
  }
}

extension Meeting {
  /// How far along the line a position is from this stretch.
  fileprivate func distance(to position: Double) -> Double {
    max(stretch.start - position, position - stretch.end, 0)
  }
}

extension Extent {
  /// A stretch of this length around the middle of this one.
  fileprivate func middle(_ length: Double) -> Extent {
    let start = (start + end - length) / 2
    return Extent(start: start, end: start + length)
  }

  fileprivate func widened(by distance: Double) -> Extent {
    Extent(start: start - distance, end: end + distance)
  }

  fileprivate func reaches(into other: Extent) -> Bool {
    start < other.end && end > other.start
  }
}
