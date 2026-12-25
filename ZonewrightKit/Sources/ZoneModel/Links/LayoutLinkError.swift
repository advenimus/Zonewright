/// Why a layout link could not be read or made.
public enum LayoutLinkError: Error, Hashable, Sendable {
  case notLayoutLink
  /// Made by a newer Zonewright.
  case newerVersion
  case damaged
  case tooLarge
  case tooManyZones
  case nameTooLong
}
