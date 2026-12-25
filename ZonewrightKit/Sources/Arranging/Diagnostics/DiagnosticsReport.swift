import Foundation

/// What a person can save and send along with a problem. It holds no window title, no name and
/// nothing that tells one Mac or person from another.
public struct DiagnosticsReport: Hashable, Sendable {
  public struct File: Hashable, Sendable, Identifiable {
    public let name: String
    public let text: String

    public var id: String { name }
  }

  /// The folder the files are in once the zip is opened.
  public static let folderName = "Zonewright Diagnostics"

  public let files: [File]

  /// Puts the files in one zip at `destination`, in place of what is there.
  public func writeZip(to destination: URL) throws {
    let manager = FileManager.default
    let scratch = manager.temporaryDirectory.appending(
      path: "zonewright-diagnostics-\(UUID().uuidString)", directoryHint: .isDirectory)
    let folder = scratch.appending(path: Self.folderName, directoryHint: .isDirectory)
    try manager.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? manager.removeItem(at: scratch) }
    for file in files {
      try Data(file.text.utf8).write(to: folder.appending(path: file.name))
    }
    try zipped(folder).write(to: destination, options: .atomic)
  }

  /// Foundation makes a zip of a folder that is read for uploading.
  private func zipped(_ folder: URL) throws -> Data {
    var coordinationError: NSError?
    var read: Result<Data, any Error>?
    NSFileCoordinator().coordinate(
      readingItemAt: folder, options: .forUploading, error: &coordinationError
    ) { zip in
      read = Result { try Data(contentsOf: zip) }
    }
    if let coordinationError { throw coordinationError }
    guard let read else { throw CocoaError(.fileReadUnknown) }
    return try read.get()
  }
}
