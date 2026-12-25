import Foundation

/// A layout as it is written to disk, in version 1 of the form. Whoever stores it keeps its id.
///
/// Anything added here needs a new version, as an older build writes back only what it knows. The
/// Library's `RecordForms` hold the way there from this one.
public struct LayoutValue: Codable, Hashable, Sendable {
  struct ZoneValue: Codable, Hashable {
    let id: UUID
    let name: String?
    let x: Double
    let y: Double
    let width: Double
    let height: Double
  }

  let name: String
  let zones: [ZoneValue]

  public init(_ layout: Layout) {
    name = layout.name
    zones = layout.zones.map { zone in
      ZoneValue(
        id: zone.id.rawValue, name: zone.name, x: zone.bounds.x, y: zone.bounds.y,
        width: zone.bounds.width, height: zone.bounds.height)
    }
  }

  /// Throws when a zone does not fit a display or two zones have one id.
  public func layout(id: LayoutID) throws -> Layout {
    let zones = try zones.map { zone in
      Zone(
        id: ZoneID(rawValue: zone.id), name: zone.name,
        bounds: try FractionalRect(
          x: zone.x, y: zone.y, width: zone.width, height: zone.height))
    }
    return try Layout(id: id, name: name, zones: zones)
  }
}
