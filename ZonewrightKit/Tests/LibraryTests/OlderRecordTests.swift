import Foundation
import Library
import Testing
import ZoneModel

private struct NoTitle: Error {}

@Suite("Records an older build wrote")
@MainActor
struct OlderRecordTests {
  private let folder = LibraryFolder()

  /// A build that writes layouts in version 2, in which a layout's title became its name.
  private let later = RecordForms(upgrades: [
    .layout: [
      { value in
        guard case .object(var fields) = value, let title = fields.removeValue(forKey: "title")
        else { throw NoTitle() }
        fields["name"] = title
        return .object(fields)
      }
    ]
  ])

  private func write(_ values: [String]) throws {
    let records = values.enumerated().map { index, value in
      """
      {"id":"00000000-0000-0000-0000-00000000000\(index)","kind":"layout","version":1,\
      "modified":"2026-12-01T00:00:00.000Z","device":"other","deleted":false,"value":\(value)}
      """
    }
    try folder.write(
      "{\"schema\":1,\"records\":[\(records.joined(separator: ","))]}", to: "library.json")
  }

  private func written() throws -> [NSDictionary] {
    let data = try Data(contentsOf: folder.url.appending(path: "library.json"))
    let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    return try #require(file["records"] as? [NSDictionary])
  }

  @Test("load in the form of this build, and are not written until they change")
  func loads() throws {
    try write([#"{"title":"One","zones":[]}"#, #"{"title":"Two","zones":[]}"#])
    let saved = try folder.text(of: "library.json")

    let library = folder.open(forms: later)

    #expect(library.layouts.map(\.name) == ["One", "Two"])
    #expect(library.notices.isEmpty)
    #expect(!library.isReadOnly)
    #expect(try folder.text(of: "library.json") == saved)
  }

  @Test("are replaced in the new version by a change, one at a time")
  func replaces() throws {
    try write([#"{"title":"One","zones":[]}"#, #"{"title":"Two","zones":[]}"#])
    let library = folder.open(forms: later)
    let untouched = try written()[1]

    try library.rename(library.layouts[0].id, to: "First")

    #expect(try written().map { $0["version"] as? Int } == [2, 1])
    #expect(try written()[1] == untouched)
    #expect(folder.open(forms: later).layouts.map(\.name) == ["First", "Two"])
    try library.delete(library.layouts[1].id)
    #expect(try written().count == 2)
    #expect(folder.open(forms: later).layouts.map(\.name) == ["First"])
  }

  @Test("that cannot be brought to the new form are kept as they were")
  func keepsWhatCannotBeUpgraded() throws {
    try write([#"{"zones":[]}"#, #"{"title":"Two","zones":[]}"#])
    let library = folder.open(forms: later)
    let odd = try written()[0]

    #expect(library.layouts.map(\.name) == ["Two"])
    try library.rename(library.layouts[0].id, to: "Second")

    #expect(try written()[0] == odd)
  }

  @Test("open read-only in the older build once one is in the new version")
  func olderBuildRefuses() throws {
    try write([#"{"title":"One","zones":[]}"#])
    let library = folder.open(forms: later)
    try library.rename(library.layouts[0].id, to: "First")

    let older = folder.open()

    #expect(older.isReadOnly)
    #expect(older.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
  }
}
