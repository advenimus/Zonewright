/// Zones that overlap, drawn one over another with the smallest on top, as `Layout.zone(at:in:)`
/// picks one.
extension [ScreenRect] {
  /// The places in the array from the bottom of the stack to the top.
  public var stackingOrder: [Int] {
    indices.sorted {
      self[$0].area != self[$1].area ? self[$0].area > self[$1].area : $0 > $1
    }
  }

  /// The largest rectangle within the one at `index` that none above it covers, the highest and then
  /// leftmost of equal ones. All of it when nothing is above, and otherwise nil when no free part
  /// measures `side` each way.
  public func uncoveredPart(at index: Int, atLeast side: Double) -> ScreenRect? {
    let above = stackingOrder.drop { $0 != index }.dropFirst()
    let covers = above.map { self[$0] }.filter { self[index].overlap(with: $0) > 0 }
    let free = covers.reduce([self[index]]) { parts, cover in
      parts.flatMap { $0.parts(outside: cover) }.withoutContained(atLeast: side)
    }
    return free.min { ($1.area, $0.y, $0.x) < ($0.area, $1.y, $1.x) }
  }

  /// Those large enough that no other one takes in, which keeps their number small under many zones.
  private func withoutContained(atLeast side: Double) -> [ScreenRect] {
    filter { $0.width >= side && $0.height >= side }
      .sorted { $0.area > $1.area }
      .reduce(into: []) { kept, part in
        if !kept.contains(where: { $0.covers(part, within: 0) }) { kept.append(part) }
      }
  }
}

extension ScreenRect {
  /// The largest rectangles of this one that stay clear of another. They may overlap each other.
  fileprivate func parts(outside other: ScreenRect) -> [ScreenRect] {
    guard other.x < right, other.right > x, other.y < bottom, other.bottom > y else {
      return [self]
    }
    var parts: [ScreenRect] = []
    if other.y > y {
      parts.append(ScreenRect(left: x, top: y, width: width, height: other.y - y))
    }
    if other.bottom < bottom {
      parts.append(
        ScreenRect(left: x, top: other.bottom, width: width, height: bottom - other.bottom))
    }
    if other.x > x {
      parts.append(ScreenRect(left: x, top: y, width: other.x - x, height: height))
    }
    if other.right < right {
      parts.append(
        ScreenRect(left: other.right, top: y, width: right - other.right, height: height))
    }
    return parts
  }
}
