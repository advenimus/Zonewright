import Foundation
import Library
import Testing
import ZoneModel

@Suite("Changing layouts")
@MainActor
struct LayoutEditingTests {
  private let folder = LibraryFolder()

  private var names: [String] {
    folder.open().layouts.map(\.name)
  }

  @Test("an added layout goes to the end and is saved with its zone names")
  func adds() throws {
    let library = folder.open()
    let zone = Zone(name: "All", bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    let full = try Layout(name: "Full", zones: [zone])

    try library.add(full)

    #expect(library.layouts == Layout.starting + [full])
    #expect(folder.open().layouts == library.layouts)
  }

  @Test("a duplicate has the same zones under ids of its own, and a name that says it is a copy")
  func duplicates() throws {
    let library = folder.open()

    let first = try library.duplicate(Layout.halves.id)
    let second = try library.duplicate(Layout.halves.id)
    try library.duplicate(Layout.halves.id)

    #expect(
      names == [
        "Three columns", "Halves", "Main and sidebar", "Halves copy", "Halves copy 2",
        "Halves copy 3",
      ])
    let copy = try #require(library.layouts.first { $0.id == first })
    #expect(copy.zones.map(\.bounds) == Layout.halves.zones.map(\.bounds))
    let ids = library.layouts.flatMap(\.zones).map(\.id)
    #expect(Set(ids).count == ids.count)
    #expect(first != second)
    #expect(library.layouts == folder.open().layouts)
  }

  @Test("a new name loses the spaces around it, and a layout cannot be left without one")
  func renames() throws {
    let library = folder.open()

    try library.rename(Layout.halves.id, to: "  Two up \n")
    #expect(throws: LibraryError.emptyName) { try library.rename(Layout.halves.id, to: "   ") }

    #expect(names == ["Three columns", "Two up", "Main and sidebar"])
    #expect(library.layouts[1].zones == Layout.halves.zones)
  }

  @Test("a new name loses what is not seen but breaks lines or turns text around")
  func cleansANewName() throws {
    let library = folder.open()

    try library.rename(Layout.halves.id, to: "\u{202E}Two\n\u{0} up\u{2069} ")
    #expect(throws: LibraryError.emptyName) {
      try library.rename(Layout.halves.id, to: "\u{202E}\u{7F}")
    }

    #expect(names == ["Three columns", "Two up", "Main and sidebar"])
  }

  @Test("layouts keep the order they are given, and new ones go after them")
  func reorders() throws {
    let library = folder.open()

    try library.move(Layout.mainAndSidebar.id, to: 0)
    #expect(names == ["Main and sidebar", "Three columns", "Halves"])
    try library.move(Layout.mainAndSidebar.id, to: 2)
    try library.duplicate(Layout.threeColumns.id)

    #expect(names == ["Three columns", "Halves", "Main and sidebar", "Three columns copy"])
    #expect(library.layouts == folder.open().layouts)
  }

  @Test("a place outside the list means its start or its end", arguments: [(-4, 0), (9, 2)])
  func movesWithinTheList(asked: Int, taken: Int) throws {
    let library = folder.open()

    try library.move(Layout.halves.id, to: asked)

    #expect(library.layouts.firstIndex { $0.id == Layout.halves.id } == taken)
  }

  @Test("a deleted layout is gone for good, and the last one cannot be deleted")
  func deletes() throws {
    let library = folder.open()

    try library.delete(Layout.threeColumns.id)
    try library.delete(Layout.halves.id)
    #expect(throws: LibraryError.lastLayout) { try library.delete(Layout.mainAndSidebar.id) }

    #expect(names == ["Main and sidebar"])
  }

  @Test("a layout that is not there cannot be changed")
  func refusesAMissingLayout() {
    let library = folder.open()
    let missing = LayoutID()

    #expect(throws: LibraryError.noSuchLayout) { try library.rename(missing, to: "New") }
    #expect(throws: LibraryError.noSuchLayout) { try library.duplicate(missing) }
    #expect(throws: LibraryError.noSuchLayout) { try library.move(missing, to: 0) }
    #expect(throws: LibraryError.noSuchLayout) { try library.delete(missing) }
  }
}
