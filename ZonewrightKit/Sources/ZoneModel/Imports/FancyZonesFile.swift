import Foundation

/// The custom layouts file of FancyZones, part of Microsoft PowerToys, as its `custom-layouts.json`
/// holds them. Spacing is not taken, as it is one setting for all layouts here.
enum FancyZonesFile {
  /// Grid shares are given in ten thousandths.
  private static let wholeShare = 10_000

  private struct Content: Decodable {
    let layouts: [Custom]

    private enum CodingKeys: String, CodingKey {
      case layouts = "custom-layouts"
    }
  }

  private struct Custom: Decodable {
    let name: String
    let zones: [LayoutFile.ZoneEntry]

    private enum CodingKeys: String, CodingKey {
      case name, type, info
    }

    init(from decoder: any Decoder) throws {
      let values = try decoder.container(keyedBy: CodingKeys.self)
      name = try values.decode(String.self, forKey: .name)
      switch try values.decode(String.self, forKey: .type) {
      case "canvas": zones = try values.decode(Canvas.self, forKey: .info).parts()
      case "grid": zones = try values.decode(Grid.self, forKey: .info).parts()
      default: throw LayoutFileError.damaged
      }
    }
  }

  /// Zones placed freely, in pixels of the display they were drawn on.
  private struct Canvas: Decodable {
    struct Rectangle: Decodable {
      let x: Double
      let y: Double
      let width: Double
      let height: Double

      private enum CodingKeys: String, CodingKey {
        case x = "X"
        case y = "Y"
        case width, height
      }
    }

    let width: Double
    let height: Double
    let zones: [Rectangle]

    private enum CodingKeys: String, CodingKey {
      case width = "ref-width"
      case height = "ref-height"
      case zones
    }

    func parts() throws -> [LayoutFile.ZoneEntry] {
      guard width > 0, height > 0 else { throw LayoutFileError.damaged }
      return try zones.map { zone in
        // What sticks out of the display is cut off, as no zone here reaches past its edge.
        let left = max(zone.x, 0)
        let top = max(zone.y, 0)
        let right = min(zone.x + zone.width, width)
        let bottom = min(zone.y + zone.height, height)
        guard right > left, bottom > top else { throw LayoutFileError.damaged }
        return LayoutFile.ZoneEntry(
          name: nil, x: left / width, y: top / height, width: (right - left) / width,
          height: (bottom - top) / height)
      }
    }
  }

  /// Rows and columns of cells, where each cell says which zone it is part of.
  private struct Grid: Decodable {
    private struct Cells {
      var rows: ClosedRange<Int>
      var columns: ClosedRange<Int>
      var count: Int
    }

    let rows: Int
    let columns: Int
    let rowShares: [Int]
    let columnShares: [Int]
    let map: [[Int]]

    private enum CodingKeys: String, CodingKey {
      case rows, columns
      case rowShares = "rows-percentage"
      case columnShares = "columns-percentage"
      case map = "cell-child-map"
    }

    func parts() throws -> [LayoutFile.ZoneEntry] {
      let tops = try Self.edges(rowShares, count: rows)
      let lefts = try Self.edges(columnShares, count: columns)
      return try zones().map { cells in
        let x = lefts[cells.columns.lowerBound]
        let y = tops[cells.rows.lowerBound]
        return LayoutFile.ZoneEntry(
          name: nil, x: x, y: y, width: lefts[cells.columns.upperBound + 1] - x,
          height: tops[cells.rows.upperBound + 1] - y)
      }
    }

    /// Where each row or column starts and the last one ends, as parts of the whole.
    private static func edges(_ shares: [Int], count: Int) throws -> [Double] {
      // Both bounds keep the sum from overflowing.
      guard count > 0, count <= LayoutFile.maximumZones, shares.count == count,
        shares.allSatisfy({ $0 > 0 && $0 <= wholeShare })
      else { throw LayoutFileError.damaged }
      // Divided by the sum, as shares rounded to whole numbers need not add up to the whole.
      let total = Double(shares.reduce(0, +))
      var sum = 0
      return [0]
        + shares.map { share in
          sum += share
          return Double(sum) / total
        }
    }

    /// The cells of each zone, in the order of the zones' numbers.
    private func zones() throws -> [Cells] {
      guard map.count == rows, map.allSatisfy({ $0.count == columns }) else {
        throw LayoutFileError.damaged
      }
      var found: [Int: Cells] = [:]
      for (row, line) in map.enumerated() {
        for (column, zone) in line.enumerated() {
          var cells = found[zone] ?? Cells(rows: row...row, columns: column...column, count: 0)
          cells.rows = cells.rows.lowerBound...row
          cells.columns =
            min(cells.columns.lowerBound, column)...max(cells.columns.upperBound, column)
          cells.count += 1
          found[zone] = cells
        }
      }
      return try (0..<found.count).map { number in
        // A zone fills its rectangle of cells, or it is not one.
        guard let cells = found[number], cells.count == cells.rows.count * cells.columns.count
        else { throw LayoutFileError.damaged }
        return cells
      }
    }
  }

  static func layouts(in data: Data) throws(LayoutFileError) -> [Layout] {
    let content: Content
    do {
      content = try JSONDecoder().decode(Content.self, from: data)
    } catch {
      throw .damaged
    }
    guard !content.layouts.isEmpty else { throw .noLayouts }
    let entries = content.layouts.map { LayoutFile.Entry(name: $0.name, zones: $0.zones) }
    try LayoutFile.check(entries)
    return try entries.map(LayoutFile.layout)
  }
}
