/// A ready-made layout used as a starting point for a new layout.
public enum LayoutTemplate: CaseIterable, Hashable, Sendable {
  // The first few are what is on show before the person asks for all.
  case halves, mainAndSidebar, centered, priority, threeColumns
  case fourColumns, topAndBottom, threeRows
  case twoByTwo, threeByTwo, threeByThree

  public var name: String {
    switch self {
    case .halves: "Halves"
    case .topAndBottom: "Top and bottom"
    case .threeColumns: "Three columns"
    case .fourColumns: "Four columns"
    case .threeRows: "Three rows"
    case .mainAndSidebar: "Main and sidebar"
    case .centered: "Centered"
    case .priority: "Priority"
    case .twoByTwo: "2 by 2 grid"
    case .threeByTwo: "3 by 2 grid"
    case .threeByThree: "3 by 3 grid"
    }
  }

  /// The zones, left to right and then top to bottom, under new ids each time.
  public func zones() -> [Zone] {
    let whole = [0.0, 1]
    let halves = [0, 0.5, 1]
    let thirds = [0, 1.0 / 3, 2.0 / 3, 1]
    return switch self {
    case .halves: grid(columns: halves, rows: whole)
    case .topAndBottom: grid(columns: whole, rows: halves)
    case .threeColumns: grid(columns: thirds, rows: whole)
    case .fourColumns: grid(columns: [0, 0.25, 0.5, 0.75, 1], rows: whole)
    case .threeRows: grid(columns: whole, rows: thirds)
    case .mainAndSidebar: grid(columns: [0, 0.7, 1], rows: whole)
    case .centered: grid(columns: [0, 0.25, 0.75, 1], rows: whole)
    case .priority:
      grid(columns: [0, 2.0 / 3], rows: whole) + grid(columns: [2.0 / 3, 1], rows: halves)
    case .twoByTwo: grid(columns: halves, rows: halves)
    case .threeByTwo: grid(columns: thirds, rows: halves)
    case .threeByThree: grid(columns: thirds, rows: thirds)
    }
  }

  /// A zone between each two neighbouring lines. Zones that touch are given the same line, so their
  /// edges meet exactly.
  private func grid(columns: [Double], rows: [Double]) -> [Zone] {
    let spans = { (lines: [Double]) in
      zip(lines, lines.dropFirst()).map { Span(start: $0, end: $1) }
    }
    return spans(rows).flatMap { row in
      spans(columns).map { Zone(bounds: FractionalRect(columns: $0, rows: row)) }
    }
  }
}

extension Zone {
  /// What a blank layout begins with: one zone that fills the display.
  public static func blank() -> [Zone] {
    let whole = Span(start: 0, end: 1)
    return [Zone(bounds: FractionalRect(columns: whole, rows: whole))]
  }
}
