extension Divider {
  /// What a window keeps when it is not known how small it can get, so that it can still be used.
  private static var smallestLength: Double { 50 }

  /// The rectangle once the line has been dragged this far, to the right or down when positive. The
  /// edge at the line moves along and the others stay. Nil for one that is not at this line.
  public func frame(of id: ID, movedBy distance: Double) -> ScreenRect? {
    if let rect = before[id] {
      let across = rect.extent(across: axis)
      return rect.with(across: Extent(start: across.start, end: across.end + distance), of: axis)
    }
    if let rect = after[id] {
      let across = rect.extent(across: axis)
      return rect.with(across: Extent(start: across.start + distance, end: across.end), of: axis)
    }
    return nil
  }

  /// How far the line can be dragged either way. It stops where a window would get smaller than it
  /// can, by the smallest width or height known of it, and where one would grow over one of `others`.
  public func travel(
    smallest: [ID: Double], beside others: [ScreenRect] = []
  ) -> ClosedRange<Double> {
    let roomBefore = before.map { id, rect in
      rect.extent(across: axis).length - (smallest[id] ?? Self.smallestLength)
    }
    let roomAfter = after.map { id, rect in
      rect.extent(across: axis).length - (smallest[id] ?? Self.smallestLength)
    }
    let back = (roomBefore + after.map { room(for: $0.key, before: $0.value, among: others) }).min()
    let forward = (roomAfter + before.map { room(for: $0.key, after: $0.value, among: others) })
      .min()
    return -max(back ?? 0, 0)...max(forward ?? 0, 0)
  }

  /// How far a window before the line can grow until it is a gap away from one of `others`.
  private func room(for id: ID, after rect: ScreenRect, among others: [ScreenRect]) -> Double {
    let meetings = meetings.filter { $0.before == id }
    let end = rect.extent(across: axis).end
    return others.filter { isOpen(rect, facing: meetings, toward: $0) }
      .map { $0.extent(across: axis).start - end }
      .filter { $0 > -1 }
      .map { $0 - meetings.narrowestGap() }
      .min() ?? .infinity
  }

  /// The same for a window after the line, which grows the other way.
  private func room(for id: ID, before rect: ScreenRect, among others: [ScreenRect]) -> Double {
    let meetings = meetings.filter { $0.after == id }
    let start = rect.extent(across: axis).start
    return others.filter { isOpen(rect, facing: meetings, toward: $0) }
      .map { start - $0.extent(across: axis).end }
      .filter { $0 > -1 }
      .map { $0 - meetings.narrowestGap() }
      .min() ?? .infinity
  }

  /// Whether nothing at the line stands between a rectangle and part of another one.
  private func isOpen(
    _ rect: ScreenRect, facing meetings: [Meeting<ID>], toward other: ScreenRect
  ) -> Bool {
    rect.extent(along: axis)
      .cut(by: meetings.map(\.stretch).joined(over: widestDividerGap))
      .contains { $0.overlaps(other.extent(along: axis)) }
  }
}

extension Collection {
  fileprivate func narrowestGap<ID>() -> Double where Element == Meeting<ID> {
    Swift.max(map(\.gap.length).min() ?? 0, 0)
  }
}

extension ScreenRect {
  fileprivate func with(across: Extent, of axis: DividerAxis) -> ScreenRect {
    ScreenRect(across: across, along: extent(along: axis), of: axis)
  }
}
