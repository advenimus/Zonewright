import Foundation

/// Something about a library file that the person is to be told.
public struct LibraryNotice: Hashable, Sendable {
  public enum File: Hashable, Sendable {
    /// Layouts, and later whatever else syncs.
    case layouts
    /// Which layout each display and Space uses, which stays on this Mac.
    case displayChoices

    var fileName: String {
      switch self {
      case .layouts: "library"
      case .displayChoices: "machine"
      }
    }
  }

  public enum Problem: Hashable, Sendable {
    /// The file was damaged, kept under this name, and the last good copy was loaded.
    case restored(URL)
    /// The file was gone, and the last good copy was loaded.
    case restoredMissing
    /// The file, or all that was left of it, was damaged and kept under this name, and there was no
    /// good copy to load.
    case startedOver(URL)
    /// A newer Zonewright wrote the file, so it is never written.
    case newerVersion
    /// The file could not be read, so it is never written.
    case unreadable
    /// As `unreadable`, and what is shown is the last good copy.
    case unreadableShowingLastGood
  }

  public let file: File
  public let problem: Problem

  public init(file: File, problem: Problem) {
    self.file = file
    self.problem = problem
  }
}
