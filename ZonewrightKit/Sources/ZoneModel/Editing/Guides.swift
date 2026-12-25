/// The lines along one axis that draw a dragged edge to them.
struct Guides {
  /// How many equal parts the grid splits the axis into, or nil without a grid.
  let divisions: Int?
  /// The edges of the display and of the other zones.
  let edges: [Double]
  let reach: Double

  /// The nearest of the grid line and the edges within reach, or the value itself when there is
  /// neither. An edge wins over a grid line as near as it is.
  func snapped(_ value: Double) -> Double {
    value + (correction(for: value) ?? 0)
  }

  /// How far the value is from the line it snaps to, or nil when there is none.
  func correction(for value: Double) -> Double? {
    var corrections = edges.map { $0 - value }.filter { abs($0) <= reach }
    if let divisions {
      let line = (value * Double(divisions)).rounded() / Double(divisions)
      corrections.append(line - value)
    }
    return corrections.min { abs($0) < abs($1) }
  }
}

extension Layout {
  /// What the edges of one zone, or of one being drawn, snap to.
  func guides(for id: ZoneID?, rules: EditRules) -> (columns: Guides, rows: Guides) {
    let others = zones.filter { $0.id != id }.map(\.bounds)
    let columns = Guides(
      divisions: rules.grid?.columns,
      edges: [0, 1] + others.flatMap { [$0.columns.start, $0.columns.end] },
      reach: rules.reach.width)
    let rows = Guides(
      divisions: rules.grid?.rows,
      edges: [0, 1] + others.flatMap { [$0.rows.start, $0.rows.end] },
      reach: rules.reach.height)
    return (columns, rows)
  }
}
