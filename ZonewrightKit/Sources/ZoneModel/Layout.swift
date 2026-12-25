import Foundation

public struct LayoutID: Hashable, Sendable {
  public let rawValue: UUID

  public init(rawValue: UUID = UUID()) {
    self.rawValue = rawValue
  }
}

public enum LayoutError: Error, Equatable {
  case repeatedZone(ZoneID)
}

/// A named set of zones for a display. A zone's number is its place in the order, starting at 1.
public struct Layout: Identifiable, Hashable, Sendable {
  public let id: LayoutID
  public let name: String
  public let zones: [Zone]

  public init(id: LayoutID = LayoutID(), name: String, zones: [Zone]) throws {
    var seen: Set<ZoneID> = []
    for zone in zones where !seen.insert(zone.id).inserted {
      throw LayoutError.repeatedZone(zone.id)
    }
    self.init(checked: id, name: name, zones: zones)
  }

  /// For zones taken from a layout that was already checked, or edited so their ids stay apart.
  init(checked id: LayoutID, name: String, zones: [Zone]) {
    self.id = id
    self.name = name
    self.zones = zones
  }
}

extension Layout {
  public func renamed(_ name: String) -> Layout {
    Layout(checked: id, name: name, zones: zones)
  }

  /// The same zones in another layout, under ids of their own, as rules point at zones by id.
  public func copied(named name: String) -> Layout {
    Layout(
      checked: LayoutID(), name: name,
      zones: zones.map { Zone(name: $0.name, bounds: $0.bounds) })
  }
}
