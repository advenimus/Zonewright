import UniformTypeIdentifiers

extension UTType {
  /// Declared to macOS in Config/Zonewright-Info.plist.
  static let zonewrightLayouts = UTType(
    exportedAs: "io.github.advenimus.zonewright.layouts", conformingTo: .json)
}
