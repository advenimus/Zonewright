import CoreFoundation
import Foundation
import ZoneModel

/// The Spaces of every display, as a private function of the window server lists them.
///
/// Each has a uuid and a number. macOS saves both, but only the uuid is known to be the same after a
/// restart, so that is the one kept.
package struct ManagedSpaces {
  /// Stands for every display without an entry of its own, as when displays share their Spaces.
  private static let mainDisplay = "Main"
  private static let desktopType = 0

  private let entries: [String: [String: Any]]

  /// Nil when the answer does not have the known form.
  package init?(_ answer: Any?) {
    guard let list = answer as? [[String: Any]] else { return nil }
    let named = list.compactMap { entry in
      (entry["Display Identifier"] as? String).map { ($0, entry) }
    }
    entries = Dictionary(named, uniquingKeysWith: { first, _ in first })
  }

  /// In the order of Mission Control. Nil when they cannot be told for this display.
  package func spaces(of display: DisplayID) -> (all: [Space], current: SpaceID)? {
    guard let entry = entries[display.rawValue] ?? entries[Self.mainDisplay],
      let current = (entry["Current Space"] as? [String: Any]).flatMap(Self.space),
      let all = (entry["Spaces"] as? [[String: Any]])?.compactMap(Self.space)
    else { return nil }
    return (all, current.id)
  }

  private static func space(_ fields: [String: Any]) -> Space? {
    guard let id = fields["uuid"] as? String, let type = fields["type"] as? Int else { return nil }
    return Space(id: SpaceID(rawValue: id), isFullScreen: type != desktopType)
  }
}

extension ManagedSpaces {
  private typealias Connection = @convention(c) () -> Int32
  private typealias CopySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?

  /// What to ask, or nil when this macOS does not have the functions.
  private static let functions: (connection: Connection, copySpaces: CopySpaces)? = {
    let anyLoadedLibrary = UnsafeMutableRawPointer(bitPattern: -2)
    guard let connection = dlsym(anyLoadedLibrary, "CGSMainConnectionID"),
      let copySpaces = dlsym(anyLoadedLibrary, "CGSCopyManagedDisplaySpaces")
    else {
      Log.desktop.notice("The Spaces functions are missing. Spaces have no layouts of their own.")
      return nil
    }
    return (
      unsafeBitCast(connection, to: Connection.self),
      unsafeBitCast(copySpaces, to: CopySpaces.self)
    )
  }()

  /// Nil when Spaces cannot be read.
  static func current() -> ManagedSpaces? {
    guard let functions else { return nil }
    return ManagedSpaces(functions.copySpaces(functions.connection())?.takeRetainedValue())
  }
}
