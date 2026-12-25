import Foundation
import Library
import Testing
import ZoneModel

@Suite("Loading the library")
@MainActor
struct LoadingTests {
  private let folder = LibraryFolder()

  @Test("a damaged file is set aside with a dated name and the last good copy loads")
  func restoresTheLastGoodCopy() throws {
    let first = folder.open()
    try first.rename(Layout.halves.id, to: "Two up")
    try folder.write("{\"schema\":1,\"records\":[", to: "library.json")

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
    let setAside = folder.url.appending(path: "library.damaged-2026-12-23T042640.json")
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .restored(setAside))])
    #expect(
      try folder.text(of: setAside.lastPathComponent) == "{\"schema\":1,\"records\":[")
    #expect(folder.open().layouts.map(\.name) == library.layouts.map(\.name))
    #expect(folder.open().notices.isEmpty)
  }

  @Test("a file that reads well becomes the last good copy, however it came to be")
  func refreshesTheLastGoodCopy() throws {
    _ = folder.open()
    let edited = try folder.text(of: "library.json")
      .replacingOccurrences(of: "Halves", with: "Edited by hand")
    try folder.write(edited, to: "library.json")

    _ = folder.open()

    #expect(try folder.text(of: "library.last-good.json") == edited)
  }

  @Test("a first run starts with the starting layouts and saves them")
  func startsWithTheStartingLayouts() {
    let library = folder.open()

    #expect(library.layouts == Layout.starting)
    #expect(library.notices.isEmpty)
    #expect(folder.files == ["library.json", "library.last-good.json"])
  }

  @Test("a damaged file with no good copy is set aside, and the person is told it starts over")
  func startsOverWithoutAGoodCopy() throws {
    try folder.write("not a library", to: "library.json")
    try folder.write("nor is this", to: "library.last-good.json")

    let library = folder.open()

    #expect(library.layouts == Layout.starting)
    let setAside = folder.url.appending(path: "library.damaged-2026-12-23T042640.json")
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .startedOver(setAside))])
    #expect(try folder.text(of: setAside.lastPathComponent) == "not a library")
    #expect(try folder.text(of: "library.previous-2026-12-23T042640.json") == "nor is this")
    #expect(folder.open().notices.isEmpty)
  }

  @Test("a second damaged file in the same second is set aside beside the first")
  func keepsEveryDamagedFile() throws {
    try folder.write("first", to: "library.json")
    _ = folder.open()
    try folder.write("second", to: "library.json")

    _ = folder.open()

    #expect(try folder.text(of: "library.damaged-2026-12-23T042640.json") == "first")
    #expect(try folder.text(of: "library.damaged-2026-12-23T042640-2.json") == "second")
  }

  @Test("a missing file comes back from the last good copy, and the person is told")
  func restoresAMissingFile() throws {
    try folder.open().rename(Layout.halves.id, to: "Two up")
    let saved = try folder.text(of: "library.json")
    try folder.remove("library.json")

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .restoredMissing)])
    #expect(!library.isReadOnly)
    #expect(try folder.text(of: "library.json") == saved)
    #expect(folder.open().notices.isEmpty)
  }

  @Test("a missing file beside a damaged copy starts over, says so and keeps the copy")
  func startsOverFromADamagedCopy() throws {
    try folder.write("left over", to: "library.last-good.json")

    let library = folder.open()

    #expect(library.layouts == Layout.starting)
    let setAside = folder.url.appending(path: "library.previous-2026-12-23T042640.json")
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .startedOver(setAside))])
    #expect(try folder.text(of: setAside.lastPathComponent) == "left over")
  }

  @Test("a missing file beside a copy from a newer version is shown, and neither is written")
  func opensANewerCopyOfAMissingFileReadOnly() throws {
    let newer = "{\"schema\":2,\"records\":[]}"
    try folder.write(newer, to: "library.last-good.json")

    let library = folder.open()

    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
    #expect(library.isReadOnly)
    #expect(folder.files == ["library.last-good.json"])
    #expect(try folder.text(of: "library.last-good.json") == newer)
  }

  @Test("a file from a newer schema is shown, and never written")
  func opensANewerFileReadOnly() throws {
    let newer = """
      {"schema":2,"records":[{"id":"44444444-4444-4444-4444-444444444444","kind":"layout",\
      "version":1,"modified":"2027-01-02T03:04:05.000Z","device":"other","deleted":false,\
      "value":{"name":"From later","zones":[]}}],"more":true}
      """
    try folder.write(newer, to: "library.json")

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["From later"])
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
    #expect(library.isReadOnly)
    #expect(throws: LibraryError.readOnly) {
      try library.rename(library.layouts[0].id, to: "Changed")
    }
    #expect(library.layouts.map(\.name) == ["From later"])
    #expect(try folder.text(of: "library.json") == newer)
    #expect(folder.files == ["library.json"])
  }

  @Test("a newer file with nothing this build can show leaves the starting layouts, unwritten")
  func showsStartingLayoutsForAForeignFile() throws {
    try folder.write("{\"schema\":9,\"shelves\":{}}", to: "library.json")

    let library = folder.open()

    #expect(library.layouts == Layout.starting)
    #expect(library.isReadOnly)
    #expect(folder.files == ["library.json"])
  }

  @Test("a file that cannot be read is left alone, and the person is told")
  func leavesAnUnreadableFile() throws {
    try FileManager.default.createDirectory(
      at: folder.url.appending(path: "library.json"), withIntermediateDirectories: true)

    let library = folder.open()

    #expect(library.layouts == Layout.starting)
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .unreadable)])
    #expect(folder.files == ["library.json"])
  }

  @Test("a file that cannot be read is left alone, and the last good copy is shown")
  func showsTheLastGoodCopyOfAnUnreadableFile() throws {
    try folder.open().rename(Layout.halves.id, to: "Two up")
    let saved = try folder.text(of: "library.json")
    try folder.setPermissions(0o000, of: "library.json")

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
    #expect(
      library.notices == [LibraryNotice(file: .layouts, problem: .unreadableShowingLastGood)])
    #expect(library.isReadOnly)
    try folder.setPermissions(0o600, of: "library.json")
    #expect(try folder.text(of: "library.json") == saved)
  }

  @Test("a damaged file that cannot be set aside is left alone, and the last good copy is shown")
  func showsTheLastGoodCopyOfAStuckDamagedFile() throws {
    try folder.open().rename(Layout.halves.id, to: "Two up")
    try folder.write("damaged", to: "library.json")
    try folder.setPermissions(0o500)
    defer { try? folder.setPermissions(0o700) }

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
    #expect(
      library.notices == [LibraryNotice(file: .layouts, problem: .unreadableShowingLastGood)])
    #expect(library.isReadOnly)
    #expect(try folder.text(of: "library.json") == "damaged")
  }

  @Test("a good copy that cannot be set aside is never written over, and is shown")
  func showsAStuckLastGoodCopy() throws {
    try folder.open().rename(Layout.halves.id, to: "Two up")
    try FileManager.default.removeItem(at: folder.url.appending(path: "library.json"))
    try folder.setPermissions(0o500)
    defer { try? folder.setPermissions(0o700) }

    let library = folder.open()

    #expect(library.layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
    #expect(
      library.notices == [LibraryNotice(file: .layouts, problem: .unreadableShowingLastGood)])
    #expect(library.isReadOnly)
  }

  @Test("a damaged file beside a newer good copy shows that copy, and neither is written")
  func opensANewerGoodCopyReadOnly() throws {
    let newer = "{\"schema\":2,\"records\":[]}"
    try folder.write("damaged", to: "library.json")
    try folder.write(newer, to: "library.last-good.json")

    let library = folder.open()

    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
    #expect(library.isReadOnly)
    #expect(try folder.text(of: "library.json") == "damaged")
    #expect(try folder.text(of: "library.last-good.json") == newer)
  }

  @Test("a good copy that can be neither read nor set aside is never written over")
  func leavesAnUnreadableGoodCopy() throws {
    try folder.write("the only copy", to: "library.last-good.json")
    try folder.setPermissions(0o000, of: "library.last-good.json")

    let library = folder.open()

    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .unreadable)])
    #expect(library.isReadOnly)
    try folder.setPermissions(0o600, of: "library.last-good.json")
    #expect(try folder.text(of: "library.last-good.json") == "the only copy")
    #expect(folder.files == ["library.last-good.json"])
  }

  @Test("a damaged file with no kept copy is never written over, even where writing works")
  func leavesADamagedFileThatCannotBeCopied() throws {
    try folder.write("damaged", to: "library.json")
    // A link to nowhere under the dated name, so that only the copy fails.
    try FileManager.default.createSymbolicLink(
      at: folder.url.appending(path: "library.damaged-2026-12-23T042640.json"),
      withDestinationURL: folder.url.appending(path: "nowhere/at-all"))

    let library = folder.open()

    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .unreadable)])
    #expect(library.isReadOnly)
    #expect(try folder.text(of: "library.json") == "damaged")
  }

  @Test("a change that cannot be written is not taken on")
  func keepsWhatIsOnDiskWhenAWriteFails() throws {
    let library = folder.open()
    let path = folder.url.path
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: path)
    defer {
      try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: path)
    }

    #expect(throws: LibraryError.saveFailed) {
      try library.rename(Layout.halves.id, to: "Two up")
    }

    #expect(library.layouts == Layout.starting)
  }

  @Test("starting layouts that could not be saved are saved with the first change")
  func savesStartingLayoutsLater() throws {
    try FileManager.default.createDirectory(
      at: folder.url, withIntermediateDirectories: true,
      attributes: [.posixPermissions: 0o500])
    let library = folder.open()
    #expect(library.layouts == Layout.starting)
    #expect(folder.files.isEmpty)
    try FileManager.default.setAttributes(
      [.posixPermissions: 0o700], ofItemAtPath: folder.url.path)

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
  }
}
