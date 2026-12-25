public enum LibraryError: Error, Hashable, Sendable {
  /// The file was written by a newer Zonewright or cannot be read.
  case readOnly
  case noSuchLayout
  case lastLayout
  case noSuchZone
  case noSuchProfile
  case lastProfile
  case noSuchScene
  case emptyName
  case saveFailed
}
