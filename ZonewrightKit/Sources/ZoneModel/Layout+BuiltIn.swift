import Foundation

/// The layouts a person starts with. Their ids are the same on every Mac, so that two Macs that sync
/// do not get each of them twice.
extension Layout {
  public static let threeColumns = threeColumns(copy: 0)
  public static let halves = builtIn(number: 2, "Halves", columns: [0.5, 0.5])
  public static let mainAndSidebar = builtIn(
    number: 3, "Main and sidebar", columns: [2.0 / 3, 1.0 / 3])

  public static let starting = [threeColumns, halves, mainAndSidebar]

  /// What takes the place of the starting layouts when all of them were deleted: three columns again,
  /// under ids that were not deleted. They too are the same on every Mac that comes to need it.
  public static func replacement(without deleted: Set<LayoutID>) -> Layout? {
    (1...UInt16.max).lazy.map(threeColumns(copy:)).first { !deleted.contains($0.id) }
  }

  private static func threeColumns(copy: UInt16) -> Layout {
    builtIn(number: 1, copy: copy, "Three columns", columns: [1.0 / 3, 1.0 / 3, 1.0 / 3])
  }

  /// Full-height columns of the given widths, side by side.
  private static func builtIn(
    number: UInt8, copy: UInt16 = 0, _ name: String, columns: [Double]
  ) -> Layout {
    do {
      var start = 0.0
      let zones = try columns.enumerated().map { index, width in
        let bounds = try FractionalRect(x: start, y: 0, width: width, height: 1)
        start += width
        return Zone(
          id: ZoneID(rawValue: builtInID(number, copy, UInt8(index + 1))), bounds: bounds)
      }
      return try Layout(
        id: LayoutID(rawValue: builtInID(number, copy, 0)), name: name, zones: zones)
    } catch {
      preconditionFailure("The built-in layout is not valid: \(error)")
    }
  }

  private static func builtInID(_ layout: UInt8, _ copy: UInt16, _ zone: UInt8) -> UUID {
    let (high, low) = (UInt8(copy >> 8), UInt8(copy & 0xFF))
    return UUID(uuid: (0x5A, 0x0E, 0, 0, 0, 0, 0x40, 0, 0x80, 0, 0, 0, high, low, layout, zone))
  }
}
