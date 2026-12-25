import Foundation
import Library
import Testing
import ZoneModel

@Suite("Which layout a Space uses on a display")
@MainActor
struct SpaceChoiceTests {
  private let folder = LibraryFolder()
  private let desk = DisplayID(rawValue: "desk")
  private let side = DisplayID(rawValue: "side")
  private let mail = SpaceID(rawValue: "mail")
  private let code = SpaceID(rawValue: "code")

  @Test("is none of its own until one is chosen, and then that one, kept on this Mac")
  func keepsTheChoice() throws {
    let library = folder.open()
    let synced = try folder.text(of: "library.json")
    #expect(library.ownLayout(of: mail, on: desk) == nil)

    try library.assign(Layout.halves.id, to: mail, on: desk)

    #expect(library.ownLayout(of: mail, on: desk) == Layout.halves)
    #expect(library.ownLayout(of: code, on: desk) == nil)
    #expect(library.layout(for: desk) == Layout.threeColumns)
    #expect(folder.open().ownLayout(of: mail, on: desk) == Layout.halves)
    #expect(try folder.text(of: "library.json") == synced)
  }

  @Test("is chosen for each display when one Space covers them all")
  func keepsDisplaysApart() throws {
    let library = folder.open()

    try library.assign(Layout.halves.id, to: mail, on: desk)
    try library.assign(Layout.mainAndSidebar.id, to: mail, on: side)
    try library.assign(nil, to: mail, on: desk)

    #expect(library.ownLayout(of: mail, on: desk) == nil)
    #expect(library.ownLayout(of: mail, on: side) == Layout.mainAndSidebar)
  }

  @Test("can be taken back, which lasts")
  func takesTheChoiceBack() throws {
    let library = folder.open()
    try library.assign(Layout.halves.id, to: mail, on: desk)

    try library.assign(nil, to: mail, on: desk)

    #expect(library.ownLayout(of: mail, on: desk) == nil)
    #expect(folder.open().ownLayout(of: mail, on: desk) == nil)
    try library.assign(Layout.mainAndSidebar.id, to: mail, on: desk)
    #expect(folder.open().ownLayout(of: mail, on: desk) == Layout.mainAndSidebar)
  }

  @Test("can be looked up by the layout, with every Space and display that chose it")
  func findsTheChoicesOfALayout() throws {
    let library = folder.open()
    try library.assign(Layout.halves.id, to: mail, on: desk)
    try library.assign(Layout.halves.id, to: mail, on: side)
    try library.assign(Layout.mainAndSidebar.id, to: code, on: desk)

    #expect(library.displaysBySpace(choosing: Layout.halves.id) == [mail: [desk, side]])
    #expect(library.displaysBySpace(choosing: Layout.mainAndSidebar.id) == [code: [desk]])
    #expect(library.displaysBySpace(choosing: Layout.threeColumns.id).isEmpty)
  }

  @Test("does not change with the display profile")
  func outlastsAProfile() throws {
    let library = folder.open()
    try library.assign(Layout.halves.id, to: mail, on: desk)

    let away = try library.addProfile(named: "Away", for: [desk], copyingLayoutsInUse: false)
    try library.activate(away)

    #expect(library.ownLayout(of: mail, on: desk) == Layout.halves)
  }

  @Test("is none when the chosen one is deleted, and the Space is said to have lost it")
  func keepsADeletedChoiceInactive() throws {
    let library = folder.open()
    try library.assign(Layout.halves.id, to: mail, on: desk)
    #expect(!library.hasLostLayout(of: mail, on: desk))

    try library.delete(Layout.halves.id)

    #expect(library.ownLayout(of: mail, on: desk) == nil)
    #expect(library.hasLostLayout(of: mail, on: desk))
    #expect(!library.hasLostLayout(of: code, on: desk))
    let again = folder.open()
    #expect(again.hasLostLayout(of: mail, on: desk))
    try again.assign(nil, to: mail, on: desk)
    #expect(!again.hasLostLayout(of: mail, on: desk))
  }

  @Test("cannot be a layout that is not there")
  func refusesAMissingLayout() {
    let library = folder.open()

    #expect(throws: LibraryError.noSuchLayout) {
      try library.assign(LayoutID(), to: mail, on: desk)
    }
  }

  @Test("tells whoever asked about each change, and of nothing when it stays the same")
  func reportsChanges() throws {
    let library = folder.open()
    var changes = 0
    library.onChange { changes += 1 }

    try library.assign(nil, to: mail, on: desk)
    #expect(changes == 0)
    #expect(!folder.files.contains("machine.json"))
    try library.assign(Layout.halves.id, to: mail, on: desk)
    try library.assign(Layout.halves.id, to: mail, on: desk)
    #expect(changes == 1)
    try library.assign(nil, to: mail, on: desk)

    #expect(changes == 2)
  }
}
