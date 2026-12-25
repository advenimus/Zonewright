import Foundation
import Library
import Testing
import ZoneModel

@Suite("Which layout each display uses")
@MainActor
struct DisplayChoiceTests {
  private let folder = LibraryFolder()
  private let desk = DisplayID(rawValue: "desk")
  private let side = DisplayID(rawValue: "side")

  @Test("is the first layout until one is assigned")
  func usesTheFirstLayout() throws {
    let library = folder.open()

    #expect(library.layout(for: desk) == Layout.threeColumns)
    try library.move(Layout.halves.id, to: 0)

    #expect(library.layout(for: desk) == Layout.halves)
    #expect(!library.hasLostLayout(for: desk))
  }

  @Test("is the one assigned to it, kept on this Mac and apart from the layouts")
  func keepsAssignments() throws {
    let library = folder.open()
    let synced = try folder.text(of: "library.json")

    try library.assign(Layout.halves.id, to: desk)

    #expect(library.layout(for: desk) == Layout.halves)
    #expect(library.layout(for: side) == Layout.threeColumns)
    #expect(folder.open().layout(for: desk) == Layout.halves)
    #expect(try folder.text(of: "library.json") == synced)
    #expect(folder.files.contains("machine.json"))
    #expect(folder.files.contains("machine.last-good.json"))
  }

  @Test("falls back to the first when the assigned one is deleted, and says it was lost")
  func keepsADeletedAssignmentInactive() throws {
    let library = folder.open()
    try library.assign(Layout.halves.id, to: desk)

    try library.delete(Layout.halves.id)

    #expect(library.layout(for: desk) == Layout.threeColumns)
    #expect(library.hasLostLayout(for: desk))
    #expect(!library.hasLostLayout(for: side))
    let again = folder.open()
    #expect(again.hasLostLayout(for: desk))
    try again.assign(Layout.mainAndSidebar.id, to: desk)
    #expect(!again.hasLostLayout(for: desk))
    #expect(again.layout(for: desk) == Layout.mainAndSidebar)
  }

  @Test("cannot be a layout that is not there")
  func refusesAMissingLayout() {
    let library = folder.open()

    #expect(throws: LibraryError.noSuchLayout) { try library.assign(LayoutID(), to: desk) }
  }

  @Test("survives damage to its file, and the person is told which file it was")
  func restoresTheChoices() throws {
    try folder.open().assign(Layout.halves.id, to: desk)
    try folder.write("{", to: "machine.json")

    let library = folder.open()

    #expect(library.layout(for: desk) == Layout.halves)
    let setAside = folder.url.appending(path: "machine.damaged-2026-12-23T042640.json")
    #expect(
      library.notices == [LibraryNotice(file: .displayChoices, problem: .restored(setAside))])
    #expect(!library.isReadOnly)
  }

  @Test("cannot be changed in a file from a newer schema, while the layouts still can")
  func refusesANewerChoicesFile() throws {
    try folder.write("{\"schema\":2,\"records\":[]}", to: "machine.json")
    let library = folder.open()

    #expect(throws: LibraryError.readOnly) { try library.assign(Layout.halves.id, to: desk) }

    #expect(try folder.text(of: "machine.json") == "{\"schema\":2,\"records\":[]}")
    try library.rename(Layout.halves.id, to: "Two up")
  }

  @Test("tells whoever asked about each change")
  func reportsChanges() throws {
    let library = folder.open()
    var changes = 0
    library.onChange { changes += 1 }

    try library.assign(Layout.halves.id, to: desk)
    try library.assign(Layout.halves.id, to: desk)
    #expect(changes == 1)
    try library.rename(Layout.halves.id, to: "Two up")

    #expect(changes == 2)
  }
}
