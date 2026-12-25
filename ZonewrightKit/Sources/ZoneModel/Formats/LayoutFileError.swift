/// Why a layout file could not be read or written.
public enum LayoutFileError: Error, Hashable, Sendable {
  case notLayoutFile
  /// Written by a newer Zonewright.
  case newerVersion
  case damaged
  case tooLarge
  case tooManyLayouts
  case tooManyZones
  case nameTooLong
  /// Another app's file with no layout in it.
  case noLayouts
  /// Another app's file with no shortcut in it.
  case noShortcuts
  /// The file could not be opened or read.
  case unreadable
  case unwritable
}
