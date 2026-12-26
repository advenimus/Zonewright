import Foundation
import Library
import Testing
import ZoneModel

@Suite("Saving shortcuts")
@MainActor
struct ShortcutSavingTests {
  private let folder = LibraryFolder()
  private let keys = KeyCombo(keyCode: 3, modifiers: [.control, .command, .shift])

  private func written() throws -> [NSDictionary] {
    let data = try Data(contentsOf: folder.url.appending(path: "library.json"))
    let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    let records = try #require(file["records"] as? [NSDictionary])
    return records.filter { $0["kind"] as? String == "shortcut" }
  }

  @Test("a first run has made no choice")
  func startsEmpty() throws {
    #expect(folder.open().shortcuts.isEmpty)
    #expect(try written().isEmpty)
  }

  @Test("chosen keys and no shortcut are both kept")
  func saves() throws {
    let library = folder.open()

    try library.saveShortcuts(["fill": .keys(keys), "moveToZone1": .unbound])

    #expect(library.shortcuts == ["fill": .keys(keys), "moveToZone1": .unbound])
    #expect(folder.open().shortcuts == library.shortcuts)
  }

  @Test("a shortcut is written as its key code and keys held, and none as unbound")
  func writesItsForm() throws {
    let library = folder.open()

    try library.saveShortcuts(["fill": .keys(keys)])
    try library.saveShortcuts(["center": .unbound])

    #expect(try written().map { $0["id"] as? String } == ["fill", "center"])
    let values = try written().map { $0["value"] as? NSDictionary }
    #expect(
      values == [
        ["keyCode": 3, "modifiers": ["control", "shift", "command"]], ["unbound": true],
      ])
  }

  @Test("a choice taken away leaves a delete marker, so that the default wins on another Mac")
  func takesAway() throws {
    let library = folder.open()
    try library.saveShortcuts(["fill": .keys(keys), "center": .unbound])

    try library.saveShortcuts(["fill": nil])

    #expect(library.shortcuts == ["center": .unbound])
    let deleted = try written().map { [$0["id"] as? String: $0["deleted"] as? Bool] }
    #expect(deleted == [["center": false], ["fill": true]])
  }

  @Test("resetting all takes every choice away and leaves the layouts")
  func resetsAll() throws {
    let library = folder.open()
    try library.saveShortcuts(["fill": .keys(keys), "center": .unbound])

    try library.resetShortcuts()

    #expect(library.shortcuts.isEmpty)
    #expect(folder.open().shortcuts.isEmpty)
    #expect(folder.open().layouts == Layout.starting)
  }

  @Test("a value this build cannot read is left as it was, and the action has no choice")
  func skipsWhatItCannotRead() throws {
    let odd = """
      {"id":"fill","kind":"shortcut","version":1,"modified":"2026-12-01T00:00:00.000Z",\
      "device":"other","deleted":false,"value":{"keyCode":3,"modifiers":["hyper"]}}
      """
    try folder.write("{\"schema\":1,\"records\":[\(odd)]}", to: "library.json")

    let library = folder.open()
    #expect(library.shortcuts.isEmpty)
    #expect(library.notices.isEmpty)
    try library.saveShortcuts(["center": .unbound])

    #expect(try written().count == 2)
  }

  @Test("a key code outside the macOS range is kept but never registered", arguments: [-1, 65536])
  func skipsInvalidKeyCode(_ code: Int) throws {
    let odd = """
      {"id":"fill","kind":"shortcut","version":1,"modified":"2026-12-01T00:00:00.000Z",\
      "device":"other","deleted":false,"value":{"keyCode":\(code),"modifiers":["command"]}}
      """
    try folder.write("{\"schema\":1,\"records\":[\(odd)]}", to: "library.json")
    let library = folder.open()
    let original = try #require(written().first)

    #expect(library.shortcuts.isEmpty)
    try library.saveShortcuts(["fill": .keys(keys)])
    #expect(try written().first == original)
    #expect(folder.open().shortcuts == ["fill": .keys(keys)])
  }

  @Test("choosing for an action keeps a value of it that this build cannot read")
  func keepsWhatItCannotReadOfTheSameAction() throws {
    let odd = """
      {"id":"fill","kind":"shortcut","version":1,"modified":"2026-12-01T00:00:00.000Z",\
      "device":"other","deleted":false,"value":{"keyCode":3,"modifiers":["hyper"]}}
      """
    try folder.write("{\"schema\":1,\"records\":[\(odd)]}", to: "library.json")
    let library = folder.open()
    let original = try #require(written().first)

    try library.saveShortcuts(["fill": .keys(keys)])
    #expect(try written().first == original)
    #expect(library.shortcuts == ["fill": .keys(keys)])

    try library.saveShortcuts(["fill": nil])
    #expect(try written().first == original)
    #expect(library.shortcuts.isEmpty)
  }

  @Test("saving a choice again as it is does not make it newer")
  func leavesUnchangedChoices() throws {
    let library = folder.open()
    try library.saveShortcuts(["fill": .keys(keys), "center": .unbound])
    let before = try written()

    folder.now += 60
    try library.saveShortcuts(["fill": .keys(keys), "center": .unbound])

    #expect(try written() == before)
  }

  @Test("a file from a newer version takes no choice")
  func refusesReadOnly() throws {
    try folder.write(#"{"schema":2,"records":[]}"#, to: "library.json")
    let library = folder.open()

    #expect(throws: LibraryError.readOnly) { try library.saveShortcuts(["fill": .unbound]) }
    #expect(library.shortcuts.isEmpty)
  }

  @Test("saving shortcuts does not count as a change to the layouts")
  func leavesLayoutsAlone() throws {
    let library = folder.open()
    var changes = 0
    library.onChange { changes += 1 }

    try library.saveShortcuts(["fill": .unbound])

    #expect(changes == 0)
  }
}
