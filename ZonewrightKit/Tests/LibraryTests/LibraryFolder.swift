import Foundation
import Library
import ZoneModel

/// A folder of its own for one test, and the library files in it. Removed when the test is over.
@MainActor
final class LibraryFolder {
  let url = FileManager.default.temporaryDirectory
    .appending(path: "zonewright-library-\(UUID().uuidString)", directoryHint: .isDirectory)
  /// What the library takes for the time.
  var now = Date(timeIntervalSince1970: 1_798_000_000)

  deinit {
    try? FileManager.default.removeItem(at: url)
  }

  func open(device: String = "this-mac", forms: RecordForms = .current) -> Library {
    Library(folder: url, device: device, now: { [unowned self] in now }, forms: forms)
  }

  var files: [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []).sorted()
  }

  func text(of name: String) throws -> String {
    try String(contentsOf: url.appending(path: name), encoding: .utf8)
  }

  /// With no name, of the folder itself.
  func setPermissions(_ permissions: Int, of name: String = "") throws {
    try FileManager.default.setAttributes(
      [.posixPermissions: permissions], ofItemAtPath: url.appending(path: name).path)
  }

  func remove(_ name: String) throws {
    try FileManager.default.removeItem(at: url.appending(path: name))
  }

  func write(_ text: String, to name: String) throws {
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    try Data(text.utf8).write(to: url.appending(path: name))
  }
}
