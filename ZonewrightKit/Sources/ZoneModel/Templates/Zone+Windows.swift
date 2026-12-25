/// A window narrower or lower than this, in points, is a palette or the like rather than a place to
/// work in.
private let smallestWindow = (width: 200.0, height: 150.0)
/// With less than this much of it showing past the windows in front, a window is as good as hidden.
private let leastShowing = 0.1
/// Edges no further apart than this, in points, are meant to be one line. Even with the largest gap
/// added this is under half the smallest window, so no window can lose its size.
private let reach = 24.0
/// One for each number key.
private let mostZones = 9

public enum WindowZonesError: Error, Equatable {
  /// No window on the display is large enough and can be seen.
  case noWindows
  /// The display asked about is not connected.
  case noDisplay
}

extension SpacedArea {
  /// Zones where the windows on a display are now, without the gap and margin they keep. The windows
  /// are listed front to back.
  public func zones(fromWindows windows: [ScreenRect]) throws(WindowZonesError) -> [Zone] {
    try Zone.fromWindows(windows.map(part), on: split, gap: spacing.gap)
  }
}

extension Zone {
  /// Zones where the windows on a display are now. The windows are listed front to back, each with
  /// its share of the gap around it.
  public static func fromWindows(
    _ windows: [ScreenRect], on area: ScreenRect, gap: Double = 0
  ) throws(WindowZonesError) -> [Zone] {
    var seen: Set<ScreenRect> = []
    let places = pulledTogether(worthAZone(windows, on: area), in: area, gap: gap)
      .filter { seen.insert($0).inserted }
    guard !places.isEmpty else { throw .noWindows }
    return readingOrder(Array(places.prefix(mostZones))).map { place in
      let columns = Span(
        start: (place.x - area.x) / area.width, end: (place.right - area.x) / area.width)
      let rows = Span(
        start: (place.y - area.y) / area.height, end: (place.bottom - area.y) / area.height)
      return Zone(bounds: FractionalRect(columns: columns, rows: rows))
    }
  }

  /// The part on the display of each window that is large enough and can be seen, front to back.
  private static func worthAZone(_ windows: [ScreenRect], on area: ScreenRect) -> [ScreenRect] {
    var inFront: [ScreenRect] = []
    var worth: [ScreenRect] = []
    for window in windows {
      guard let shown = window.clipped(to: area) else { continue }
      // Mostly off this display means the window belongs to another one.
      if shown.area >= window.area / 2, shown.width >= smallestWindow.width,
        shown.height >= smallestWindow.height,
        shown.showingArea(behind: inFront) >= shown.area * leastShowing
      {
        worth.append(shown)
      }
      inFront.append(shown)
    }
    return worth
  }

  private static func pulledTogether(
    _ windows: [ScreenRect], in area: ScreenRect, gap: Double
  ) -> [ScreenRect] {
    let columns = drawnToLines(
      windows.flatMap { [.start($0.x), .end($0.right)] }, from: area.x, to: area.right, gap: gap)
    let rows = drawnToLines(
      windows.flatMap { [.start($0.y), .end($0.bottom)] }, from: area.y, to: area.bottom, gap: gap)
    return windows.indices.map { index in
      let (first, second) = (2 * index, 2 * index + 1)
      return ScreenRect(
        left: columns[first], top: rows[first], width: columns[second] - columns[first],
        height: rows[second] - rows[first])
    }
  }

  /// Each edge along one axis, in the order given, moved to its line: an end of the display when it
  /// is near one, and otherwise halfway between the outermost of the edges that share its line.
  private static func drawnToLines(
    _ edges: [WindowEdge], from start: Double, to end: Double, gap: Double
  ) -> [Double] {
    var drawn = edges.map(\.position)
    var lines: [[Int]] = []
    for index in edges.indices.sorted(by: { edges[$0].position < edges[$1].position }) {
      let edge = edges[index]
      if edge.position - start <= reach {
        drawn[index] = start
      } else if end - edge.position <= reach {
        drawn[index] = end
      } else if let line = lines.firstIndex(where: { line in
        line.allSatisfy { edges[$0].isOnOneLine(with: edge, gap: gap) }
      }) {
        lines[line].append(index)
      } else {
        lines.append([index])
      }
    }
    for line in lines {
      guard let first = line.first, let last = line.last else { continue }
      let middle = ((edges[first].position + edges[last].position) / 2).rounded()
      for index in line { drawn[index] = middle }
    }
    return drawn
  }

  /// Row by row, each from left to right. A window is in a row when it starts above the middle of
  /// the row's highest one, so that tops that differ a little still read left to right.
  private static func readingOrder(_ windows: [ScreenRect]) -> [ScreenRect] {
    var rows: [[ScreenRect]] = []
    for window in windows.sorted(by: { ($0.y, $0.x) < ($1.y, $1.x) }) {
      if let highest = rows.last?.first, window.y < highest.y + highest.height / 2 {
        rows[rows.count - 1].append(window)
      } else {
        rows.append([window])
      }
    }
    return rows.flatMap { row in row.sorted { ($0.x, $0.y) < ($1.x, $1.y) } }
  }
}

/// One edge of a window along an axis, with the window's share of the gap added.
private enum WindowEdge {
  /// The left or top one.
  case start(Double)
  /// The right or bottom one.
  case end(Double)

  var position: Double {
    switch self {
    case .start(let position), .end(let position): position
    }
  }

  /// Windows that touch have no gap yet, so with their shares of it they overlap by a whole one.
  func isOnOneLine(with other: WindowEdge, gap: Double) -> Bool {
    switch (self, other) {
    case (.start(let start), .end(let end)), (.end(let end), .start(let start)):
      (-reach...reach + gap).contains(end - start)
    case (.start, .start), (.end, .end):
      abs(position - other.position) <= reach
    }
  }
}

extension ScreenRect {
  /// The part inside another rectangle, or nil when they share none.
  fileprivate func clipped(to other: ScreenRect) -> ScreenRect? {
    let left = max(x, other.x)
    let top = max(y, other.y)
    let width = min(right, other.right) - left
    let height = min(bottom, other.bottom) - top
    guard width > 0, height > 0 else { return nil }
    return ScreenRect(left: left, top: top, width: width, height: height)
  }

  /// How much of it shows with other rectangles lying on it, in square points.
  fileprivate func showingArea(behind covers: [ScreenRect]) -> Double {
    covers.reduce([self]) { parts, cover in parts.flatMap { $0.parts(outside: cover) } }
      .reduce(0) { $0 + $1.area }
  }

  /// What is left of it around another rectangle: the strips above and below that one, and the
  /// pieces left and right of it in between.
  private func parts(outside other: ScreenRect) -> [ScreenRect] {
    guard let shared = clipped(to: other) else { return [self] }
    let pieces = [
      (x, y, width, shared.y - y),
      (x, shared.bottom, width, bottom - shared.bottom),
      (x, shared.y, shared.x - x, shared.height),
      (shared.right, shared.y, right - shared.right, shared.height),
    ]
    return pieces.filter { $0.2 > 0 && $0.3 > 0 }
      .map { ScreenRect(left: $0.0, top: $0.1, width: $0.2, height: $0.3) }
  }
}
