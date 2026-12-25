import Library

extension Library {
  /// Whether there is nothing about display profiles worth a list: only the one Zonewright starts
  /// with, and no scene for it to bring.
  public var hasOnlyStartingProfile: Bool {
    profiles.map(\.id) == [.default] && scenes.isEmpty
  }
}
