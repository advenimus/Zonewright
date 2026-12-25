import ZoneModel

public struct ProfileID: Hashable, Sendable {
  /// The built-in profile.
  public static let `default` = ProfileID(rawValue: "default")

  package let rawValue: String

  package init(rawValue: String) {
    self.rawValue = rawValue
  }
}

/// A named choice of which layout each display uses.
public struct DisplayProfile: Identifiable, Hashable, Sendable {
  public let id: ProfileID
  public let name: String
  /// The displays it is for: those connected when it was made. The built-in one is for any.
  public let displays: Set<DisplayID>

  package init(id: ProfileID, name: String, displays: Set<DisplayID>) {
    self.id = id
    self.name = name
    self.displays = displays
  }
}
