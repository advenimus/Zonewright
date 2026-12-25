import AppKit
import ZoneModel

/// The file macOS shows behind the windows of a display.
struct WallpaperFile: Hashable, Sendable {
  /// What macOS keeps for the person. Reading a file there makes macOS ask them for leave.
  private static let guardedFolders = [
    "Desktop", "Documents", "Downloads", "Library/Mobile Documents", "Library/CloudStorage",
    "Library/Containers", "Library/Group Containers",
  ]
  private static let otherVolumes = "/Volumes"

  let url: URL
  /// So that a new picture under an old name counts as another file.
  let modified: Date?

  /// The one on a display now. Nil when macOS names none, or when it is where Zonewright could not
  /// read it without a question to the person, which a picture is not worth.
  @MainActor
  static func current(on display: DisplayID) -> WallpaperFile? {
    guard let screen = NSScreen.screens.first(where: { MacDisplays.id(of: $0) == display }),
      let url = NSWorkspace.shared.desktopImageURL(for: screen)
    else { return nil }
    return WallpaperFile(url, home: .homeDirectory)
  }

  init?(_ url: URL, home: URL) {
    guard url.isFileURL, !Self.isGuarded(url, home: home) else { return nil }
    let file = url.resolvingSymlinksInPath()
    guard !Self.isGuarded(file, home: home) else { return nil }
    self.url = file
    modified =
      try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
  }

  private static func isGuarded(_ url: URL, home: URL) -> Bool {
    let path = url.standardizedFileURL.pathComponents
    let folders =
      guardedFolders.map { home.appending(path: $0) } + [URL(filePath: otherVolumes)]
    return folders.contains { path.starts(with: $0.standardizedFileURL.pathComponents) }
  }
}
