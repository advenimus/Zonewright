import Foundation

/// Stays the same when a zone is moved, resized or renumbered.
public struct ZoneID: Hashable, Sendable {
  public let rawValue: UUID

  public init(rawValue: UUID = UUID()) {
    self.rawValue = rawValue
  }
}

/// A rectangle on a display that a window can be placed into.
public struct Zone: Identifiable, Hashable, Sendable {
  public let id: ZoneID
  public let name: String?
  public let bounds: FractionalRect

  public init(id: ZoneID = ZoneID(), name: String? = nil, bounds: FractionalRect) {
    self.id = id
    self.name = name
    self.bounds = bounds
  }

  /// The zone's rectangle on a display with the given usable area, in whole points.
  public func frame(in usableArea: ScreenRect) -> ScreenRect {
    bounds.frame(in: usableArea)
  }
}
