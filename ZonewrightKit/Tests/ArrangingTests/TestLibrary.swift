import Arranging
import DesktopKit
import Foundation
import Library
import ZoneModel

/// Holds every library folder of one test run, and is removed when the run ends.
private let libraryFolders = FileManager.default.temporaryDirectory
  .appending(path: "zonewright-arranging-\(UUID().uuidString)", directoryHint: .isDirectory)

private let removeLibraryFoldersAtExit: Void = {
  atexit { try? FileManager.default.removeItem(at: libraryFolders) }
}()

/// A folder for one library, not yet made.
func newLibraryFolder() -> URL {
  removeLibraryFoldersAtExit
  return libraryFolders.appending(path: UUID().uuidString, directoryHint: .isDirectory)
}

/// A library of its own that starts with the given layouts.
@MainActor
func makeLibrary(_ layouts: [Layout], in folder: URL = newLibraryFolder()) -> Library {
  Library(folder: folder, device: "test", startingLayouts: layouts)
}

extension Arranger {
  /// An arranger whose every display uses one layout.
  convenience init(
    desktop: any Desktop, layout: Layout,
    now: @escaping @MainActor () -> ContinuousClock.Instant = { .now }
  ) {
    self.init(desktop: desktop, library: makeLibrary([layout]), now: now)
  }
}
