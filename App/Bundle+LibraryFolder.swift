import Foundation

extension Bundle {
  private static let releasedIdentifier = "io.github.advenimus.zonewright"

  /// Where this build keeps its library. Any build but the released app has a folder apart, so that
  /// trying one out cannot change the layouts a person works with.
  var libraryFolder: URL {
    let isReleased = bundleIdentifier == Self.releasedIdentifier
    return .applicationSupportDirectory.appending(
      path: isReleased ? "Zonewright" : "Zonewright Development", directoryHint: .isDirectory)
  }
}
