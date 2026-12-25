import ZoneModel

/// One row of the panel for the arrow keys.
struct PanelRow {
  struct Place {
    let spot: PanelSpot
    /// How far its middle is from the left, as a share of the width.
    let middle: Double
  }

  let places: [Place]

  init(_ places: [Place]) {
    self.places = places
  }

  /// Places of one width, side by side. `columns` is how many there is room for.
  init(_ spots: [PanelSpot], columns: Int) {
    places = spots.enumerated().map { index, spot in
      Place(spot: spot, middle: (Double(index) + 0.5) / Double(columns))
    }
  }

  /// Places of one width in as many rows as they need.
  static func grid(_ spots: [PanelSpot], columns: Int) -> [PanelRow] {
    stride(from: 0, to: spots.count, by: columns).map { start in
      PanelRow(Array(spots[start..<min(start + columns, spots.count)]), columns: columns)
    }
  }

  func index(of spot: PanelSpot) -> Int? {
    places.firstIndex { $0.spot == spot }
  }

  /// The one above or below something with its middle there.
  func nearest(to middle: Double) -> PanelSpot? {
    places.min { abs($0.middle - middle) < abs($1.middle - middle) }?.spot
  }

  /// The one beside it, or itself at the end of the row.
  func spot(beside index: Int, _ direction: Direction) -> PanelSpot {
    let next = direction == .left ? index - 1 : index + 1
    return places[min(max(next, 0), places.count - 1)].spot
  }
}
