/// Which way a divider runs. A vertical one has windows to its left and right.
public enum DividerAxis: Hashable, Sendable, CaseIterable {
  case vertical
  case horizontal
}

/// The line between neighbouring rectangles that can be dragged to resize those on both sides.
public struct Divider<ID: Hashable & Sendable>: Hashable, Sendable {
  public let axis: DividerAxis
  /// Those to the left of a vertical line or above a horizontal one.
  public let before: [ID: ScreenRect]
  /// Those to the right of a vertical line or below a horizontal one.
  public let after: [ID: ScreenRect]
}

/// The widest gap between two rectangles that still meet.
let widestDividerGap = 40.0

/// A stretch of a divider with one rectangle on either side.
struct Meeting<ID: Hashable & Sendable> {
  let before: ID
  let after: ID
  /// From the edge before the line to the one after it.
  let gap: Extent
  /// The part of the line both rectangles reach.
  let stretch: Extent
}

extension Divider {
  /// Every line along which some of these rectangles meet. Those that share a stretch of a line, one
  /// facing another, belong together, as moving one alone would open a gap or cover the other.
  public static func all(among rects: [ID: ScreenRect]) -> [Divider] {
    DividerAxis.allCases.flatMap { axis in
      groups(of: Self.meetings(of: rects, with: rects, along: axis)).map { group in
        Divider(
          axis: axis, before: rects.filter { group.before.contains($0.key) },
          after: rects.filter { group.after.contains($0.key) })
      }
    }
  }

  var meetings: [Meeting<ID>] {
    Self.meetings(of: before, with: after, along: axis)
  }

  private static func meetings(
    of before: [ID: ScreenRect], with after: [ID: ScreenRect], along axis: DividerAxis
  ) -> [Meeting<ID>] {
    before.flatMap { id, rect in
      after.compactMap { nextID, next in
        guard id != nextID, let (gap, stretch) = rect.meeting(next, along: axis) else { return nil }
        return Meeting(before: id, after: nextID, gap: gap, stretch: stretch)
      }
    }
  }

  private static func groups(
    of meetings: [Meeting<ID>]
  ) -> [(before: Set<ID>, after: Set<ID>)] {
    meetings.reduce(into: []) { groups, meeting in
      let isTouched = { (group: (before: Set<ID>, after: Set<ID>)) in
        group.before.contains(meeting.before) || group.after.contains(meeting.after)
      }
      let touched = groups.filter(isTouched)
      groups.removeAll(where: isTouched)
      groups.append(
        touched.reduce(into: ([meeting.before], [meeting.after])) { merged, group in
          merged.0.formUnion(group.before)
          merged.1.formUnion(group.after)
        })
    }
  }
}

extension ScreenRect {
  /// The gap to a rectangle that begins where this one ends, on the far side of such a line, and the
  /// stretch where they face each other. Nil when they do not meet. Apps may round what they are
  /// given, so less than a point too close still counts.
  fileprivate func meeting(
    _ next: ScreenRect, along axis: DividerAxis
  ) -> (gap: Extent, stretch: Extent)? {
    let gap = Extent(start: extent(across: axis).end, end: next.extent(across: axis).start)
    guard gap.length > -1, gap.length <= widestDividerGap,
      let stretch = extent(along: axis).shared(with: next.extent(along: axis))
    else { return nil }
    return (gap, stretch)
  }
}
