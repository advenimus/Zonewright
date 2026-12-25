import Foundation
import Library
import Testing
import ZoneModel

@Suite("Records in the library file")
@MainActor
struct RecordTests {
  private let folder = LibraryFolder()

  private func record(
    _ id: String, kind: String = "layout", version: Int = 1, deleted: Bool = false,
    modified: String = "2026-12-01T00:00:00.000Z", value: String?
  ) -> String {
    let value = value.map { ",\"value\":\($0)" } ?? ""
    return """
      {"id":"\(id)","kind":"\(kind)","version":\(version),"modified":"\(modified)",\
      "device":"other","deleted":\(deleted)\(value)}
      """
  }

  private let good = "55555555-5555-5555-5555-555555555555"
  private let goodValue = #"{"name":"Kept","zones":[]}"#

  private func write(_ records: [String]) throws {
    try folder.write(
      "{\"schema\":1,\"records\":[\(records.joined(separator: ","))]}", to: "library.json")
  }

  /// The records on disk, each as its fields.
  private func written() throws -> [NSDictionary] {
    let data = try Data(contentsOf: folder.url.appending(path: "library.json"))
    let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    return try #require(file["records"] as? [NSDictionary])
  }

  private func parsed(_ record: String) throws -> NSDictionary {
    try #require(try JSONSerialization.jsonObject(with: Data(record.utf8)) as? NSDictionary)
  }

  @Test("a bad record, or a kind from a newer build, is skipped and written back as it was")
  func keepsWhatItCannotRead() throws {
    let unknown = [
      record("66666666-6666-6666-6666-666666666666", value: #"{"name":7}"#),
      record("not-a-uuid", value: goodValue),
      record(
        "scene-1", kind: "scene", version: 2,
        value: #"{"tiles":[0.5,3,true,null,12345678901234567]}"#),
      #"{"id":"88888888-8888-8888-8888-888888888888","novelty":1}"#,
    ]
    try write(unknown + [record(good, value: goodValue)])

    let library = folder.open()
    #expect(library.layouts.map(\.name) == ["Kept"])
    #expect(library.notices.isEmpty)
    try library.rename(library.layouts[0].id, to: "Still kept")

    let after = try written()
    #expect(try Array(after.prefix(unknown.count)) == unknown.map(parsed))
    #expect(after.count == unknown.count + 1)
  }

  @Test(
    "a record a newer build wrote makes the file read-only",
    arguments: ["layout", "layoutOrder"])
  func opensNewerRecordsReadOnly(kind: String) throws {
    let newer = record("layouts", kind: kind, version: 2, value: #"{"tiles":[]}"#)
    try write([record(good, value: goodValue), newer])
    let saved = try folder.text(of: "library.json")

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Kept"])
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
    #expect(library.isReadOnly)
    #expect(try folder.text(of: "library.json") == saved)
  }

  @Test("a display is not told its layout was deleted when a newer build wrote that layout")
  func doesNotCallANewerLayoutDeleted() throws {
    let display = DisplayID(rawValue: "desk")
    try folder.open().assign(Layout.halves.id, to: display)
    try write([
      record(good, value: goodValue),
      record(Layout.halves.id.rawValue.uuidString, version: 2, value: #"{"tiles":[]}"#),
    ])

    let library = folder.open()

    #expect(library.layout(for: display).name == "Kept")
    #expect(!library.hasLostLayout(for: display))
  }

  @Test("a change to something a newer build wrote is refused")
  func refusesToChangeANewerRecord() throws {
    let order = record("layouts", kind: "layoutOrder", version: 2, value: #"{"rows":[]}"#)
    try write([record(good, value: goodValue), order])
    let library = folder.open()

    #expect(throws: LibraryError.readOnly) { try library.move(library.layouts[0].id, to: 0) }

    #expect(try written().last == parsed(order))
  }

  @Test("a record that cannot be read stays when another takes over its id")
  func neverReplacesWhatItCannotRead() throws {
    let odd = [
      record(Layout.halves.id.rawValue.uuidString, value: #"{"name":7}"#),
      record("layouts", kind: "layoutOrder", value: #"{"rows":[]}"#),
    ]
    try write(odd)

    let library = folder.open()
    #expect(library.layouts == Layout.starting)
    try library.move(Layout.mainAndSidebar.id, to: 0)

    #expect(try Array(written().prefix(2)) == odd.map(parsed))
    #expect(
      folder.open().layouts == [Layout.mainAndSidebar, Layout.threeColumns, Layout.halves])
  }

  @Test("of two records with one id the first counts, and a change leaves only one")
  func mergesRepeatedRecords() throws {
    try write([
      record(good, value: goodValue), record(good, value: #"{"name":"Second","zones":[]}"#),
    ])
    let library = folder.open()
    #expect(library.layouts.map(\.name) == ["Kept"])

    try library.rename(library.layouts[0].id, to: "Only")

    #expect(try written().count == 1)
    #expect(folder.open().layouts.map(\.name) == ["Only"])
  }

  @Test("the starting layouts are dated long ago, so that any change on another Mac is newer")
  func datesStartingLayoutsLongAgo() throws {
    _ = folder.open()

    let dates = try written().map { $0["modified"] as? String }

    #expect(dates == Array(repeating: "1970-01-01T00:00:00.000Z", count: 3))
  }

  @Test("a change is dated later than what it changes, also when that has a date still to come")
  func datesAChangeAfterWhatItChanges() throws {
    try write([record(good, modified: "2031-05-01T00:00:00.123Z", value: goodValue)])
    let library = folder.open()

    try library.rename(library.layouts[0].id, to: "Later")
    #expect(try written()[0]["modified"] as? String == "2031-05-01T00:00:00.124Z")

    try library.add(Layout.halves)
    try library.delete(library.layouts[0].id)
    #expect(
      try written().map { $0["modified"] as? String }
        == ["2031-05-01T00:00:00.125Z", "2026-12-23T04:26:40.000Z"])
  }

  private func marker(_ layout: Layout) -> String {
    record(
      layout.id.rawValue.uuidString, deleted: true, modified: "2026-12-20T00:00:00.000Z",
      value: nil)
  }

  @Test("a starting layout that was deleted does not come back when no layout is left")
  func leavesDeletedStartingLayoutsOut() throws {
    try write([marker(Layout.halves)])

    #expect(folder.open().layouts == [Layout.threeColumns, Layout.mainAndSidebar])

    #expect(try written().first == parsed(marker(Layout.halves)))
    #expect(folder.open().layouts == [Layout.threeColumns, Layout.mainAndSidebar])
  }

  @Test("with every starting layout deleted and none left, there is one new layout")
  func makesANewLayoutWhenAllAreDeleted() throws {
    let markers = Layout.starting.map(marker)
    try write(markers)

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Three columns"])
    #expect(
      library.layouts.map(\.id.rawValue.uuidString) == ["5A0E0000-0000-4000-8000-000000010100"])
    #expect(
      library.layouts[0].zones.map(\.id.rawValue.uuidString) == [
        "5A0E0000-0000-4000-8000-000000010101",
        "5A0E0000-0000-4000-8000-000000010102",
        "5A0E0000-0000-4000-8000-000000010103",
      ])
    #expect(try Array(written().prefix(3)) == markers.map(parsed))
    #expect(folder.open().layouts == library.layouts)
  }

  @Test("with that one deleted too, there is another")
  func makesAnotherNewLayout() throws {
    try write(Layout.starting.map(marker))
    let first = folder.open().layouts[0]
    try write((Layout.starting + [first]).map(marker))

    let layouts = folder.open().layouts

    #expect(layouts.map(\.name) == ["Three columns"])
    #expect(layouts.map(\.id.rawValue.uuidString) == ["5A0E0000-0000-4000-8000-000000020100"])
  }

  @Test("a delete leaves a marker, with the time and this Mac, for 90 days")
  func expiresDeleteMarkers() throws {
    let library = folder.open(device: "desk")
    try library.delete(Layout.halves.id)
    let marker = try #require(
      try written().first { $0["id"] as? String == Layout.halves.id.rawValue.uuidString })
    #expect(marker["deleted"] as? Bool == true)
    #expect(marker["device"] as? String == "desk")
    #expect(marker["modified"] as? String == "2026-12-23T04:26:40.000Z")
    #expect(marker["value"] == nil)

    folder.now += 89 * 24 * 60 * 60
    try library.rename(Layout.threeColumns.id, to: "Thirds")
    #expect(try written().count { $0["deleted"] as? Bool == true } == 1)

    folder.now += 2 * 24 * 60 * 60
    try library.rename(Layout.threeColumns.id, to: "Three")
    #expect(try written().count { $0["deleted"] as? Bool == true } == 0)
    #expect(folder.open().layouts.map(\.name) == ["Three", "Main and sidebar"])
  }

  @Test("an old delete marker a newer build wrote is left alone")
  func keepsForeignDeleteMarkers() throws {
    let marker = record(
      "gone", kind: "scene", deleted: true, modified: "2020-01-01T00:00:00.000Z", value: nil)
    try write([marker, record(good, value: goodValue)])
    let library = folder.open()

    try library.rename(library.layouts[0].id, to: "Changed")

    #expect(try written().first == parsed(marker))
  }
}
