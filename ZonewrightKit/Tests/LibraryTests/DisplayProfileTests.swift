import Foundation
import Library
import Testing
import ZoneModel

@Suite("Display profiles")
@MainActor
struct DisplayProfileTests {
  private let folder = LibraryFolder()
  private let desk = DisplayID(rawValue: "desk")
  private let side = DisplayID(rawValue: "side")

  private func names(_ library: Library) -> [String] {
    library.profiles.map(\.name)
  }

  @Test("begin with the built-in one, which is for any display and in use")
  func beginsWithTheBuiltInOne() {
    let library = folder.open()

    #expect(library.profiles.map(\.id) == [.default])
    #expect(names(library) == ["Default"])
    #expect(library.profiles[0].displays.isEmpty)
    #expect(library.activeProfile == .default)
  }

  @Test("made from the current setup keep the layouts in use, and empty ones use the first")
  func addsAProfile() throws {
    let library = folder.open()
    try library.assign(Layout.halves.id, to: desk)

    let copy = try library.addProfile(
      named: " Desk ", for: [desk, side], copyingLayoutsInUse: true)
    let empty = try library.addProfile(named: "Empty", for: [desk], copyingLayoutsInUse: false)

    #expect(names(library) == ["Default", "Desk", "Empty"])
    #expect(library.profiles[1].displays == [desk, side])
    #expect(library.activeProfile == .default)
    try library.move(Layout.mainAndSidebar.id, to: 0)
    try library.activate(copy)
    #expect(library.layout(for: desk) == Layout.halves)
    #expect(library.layout(for: side) == Layout.threeColumns)
    try library.activate(empty)
    #expect(library.layout(for: desk) == Layout.mainAndSidebar)
    #expect(throws: LibraryError.emptyName) {
      try library.addProfile(named: " ", for: [desk], copyingLayoutsInUse: true)
    }
  }

  @Test("keep their own choices, are kept on this Mac, and do not grow")
  func keepsItsOwnChoices() throws {
    let library = folder.open()
    let synced = try folder.text(of: "library.json")
    let profile = try library.addProfile(named: "Desk", for: [desk], copyingLayoutsInUse: false)
    try library.activate(profile)

    try library.assign(Layout.halves.id, to: side)

    let again = folder.open()
    #expect(again.activeProfile == profile)
    #expect(again.layout(for: side) == Layout.halves)
    #expect(again.profiles[1].displays == [desk])
    try again.activate(.default)
    #expect(again.layout(for: side) == Layout.threeColumns)
    #expect(try folder.text(of: "library.json") == synced)
  }

  @Test("go by the displays that last settled, which are remembered on this Mac only")
  func remembersTheSettledDisplays() throws {
    let library = folder.open()
    let synced = try folder.text(of: "library.json")
    #expect(library.settledDisplays == nil)

    library.noteSettledDisplays([desk, side])

    #expect(folder.open().settledDisplays == [desk, side])
    #expect(try folder.text(of: "library.json") == synced)
  }

  @Test("can be renamed, the built-in one too")
  func renames() throws {
    let library = folder.open()

    try library.renameProfile(.default, to: "Anywhere")

    #expect(names(folder.open()) == ["Anywhere"])
    #expect(throws: LibraryError.emptyName) { try library.renameProfile(.default, to: "") }
  }

  @Test("can all be deleted but the last one, and the built-in one stays deleted")
  func deletes() throws {
    let library = folder.open()
    #expect(throws: LibraryError.lastProfile) { try library.deleteProfile(.default) }
    let profile = try library.addProfile(named: "Desk", for: [desk], copyingLayoutsInUse: false)

    try library.deleteProfile(.default)

    #expect(names(library) == ["Desk"])
    #expect(library.activeProfile == profile)
    #expect(throws: LibraryError.lastProfile) { try library.deleteProfile(profile) }
    // Long after its delete marker is gone.
    folder.now += 100 * 24 * 60 * 60
    try library.assign(Layout.halves.id, to: desk)
    #expect(names(folder.open()) == ["Desk"])
  }
}
