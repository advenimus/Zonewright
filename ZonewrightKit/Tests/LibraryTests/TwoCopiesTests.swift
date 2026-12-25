import Darwin
import Foundation
import Library
import Testing
import ZoneModel

/// Each open library stands for a running copy of the app.
@Suite("Two running copies with one folder")
@MainActor
struct TwoCopiesTests {
  private let folder = LibraryFolder()
  private let desk = DisplayID(rawValue: "desk")
  private let side = DisplayID(rawValue: "side")

  @Test("keep each other's changes, and show them after a change of their own")
  func keepBothChanges() throws {
    let (first, second) = (folder.open(), folder.open())
    var changes = 0
    second.onChange { changes += 1 }

    try first.rename(Layout.threeColumns.id, to: "Thirds")
    try second.rename(Layout.halves.id, to: "Two up")

    #expect(second.layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    #expect(folder.open().layouts == second.layouts)
    #expect(changes == 1)
  }

  @Test("keep new zones when the other renames that layout")
  func renamesTheLayoutAsSaved() throws {
    let (first, second) = (folder.open(), folder.open())
    let whole = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    let edited = try ZoneModel.Layout(id: Layout.halves.id, name: "Halves", zones: [whole])

    try first.update(edited)
    try second.rename(Layout.halves.id, to: "One")

    #expect(folder.open().layouts[1] == edited.renamed("One"))
  }

  @Test("keep each other's choices for displays")
  func keepBothChoices() throws {
    let (first, second) = (folder.open(), folder.open())

    try first.assign(Layout.halves.id, to: desk)
    try second.assign(Layout.mainAndSidebar.id, to: side)

    let after = folder.open()
    #expect(after.layout(for: desk) == Layout.halves)
    #expect(after.layout(for: side) == Layout.mainAndSidebar)
    #expect(second.layout(for: desk) == Layout.halves)
  }

  @Test("a change to a layout the other deleted is refused, and then it is no longer shown")
  func refusesWhatTheOtherDeleted() throws {
    let (first, second) = (folder.open(), folder.open())
    var changes = 0
    second.onChange { changes += 1 }
    try first.delete(Layout.halves.id)

    #expect(throws: LibraryError.noSuchLayout) {
      try second.rename(Layout.halves.id, to: "Two up")
    }

    #expect(second.layouts == [Layout.threeColumns, Layout.mainAndSidebar])
    #expect(changes == 1)
    try first.delete(Layout.threeColumns.id)
    #expect(throws: LibraryError.lastLayout) { try second.delete(Layout.mainAndSidebar.id) }
  }

  @Test("a file a newer version wrote meanwhile is not written over, and the person is told")
  func refusesAFileThatBecameNewer() throws {
    let library = folder.open()
    let newer = "{\"schema\":2,\"records\":[],\"more\":true}"
    try folder.write(newer, to: "library.json")

    #expect(throws: LibraryError.readOnly) {
      try library.rename(Layout.halves.id, to: "Two up")
    }

    #expect(try folder.text(of: "library.json") == newer)
    #expect(library.isReadOnly)
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
  }

  @Test("a file damaged meanwhile comes back from the last good copy, with the change in it")
  func recoversBeforeAChange() throws {
    let (first, second) = (folder.open(), folder.open())
    try first.rename(Layout.threeColumns.id, to: "Thirds")
    try folder.write("damaged", to: "library.json")

    try second.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    let setAside = folder.url.appending(path: "library.damaged-2026-12-23T042640.json")
    #expect(second.notices == [LibraryNotice(file: .layouts, problem: .restored(setAside))])
  }

  @Test("with the file and its good copy both damaged meanwhile, what was shown is saved again")
  func keepsWhatIsShownWhenBothAreDamaged() throws {
    let library = folder.open()
    try library.rename(Layout.threeColumns.id, to: "Thirds")
    try folder.write("damaged", to: "library.json")
    try folder.write("also damaged", to: "library.last-good.json")

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    let setAside = folder.url.appending(path: "library.damaged-2026-12-23T042640.json")
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .restored(setAside))])
    #expect(try folder.text(of: "library.previous-2026-12-23T042640.json") == "also damaged")
  }

  @Test("a folder removed meanwhile is made again with what was shown")
  func keepsWhatIsShownWhenAllIsGone() throws {
    let library = folder.open()
    try library.rename(Layout.threeColumns.id, to: "Thirds")
    try folder.remove("")

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
  }

  @Test("a change waits until the other is done with the folder")
  func waitsForTheOther() throws {
    let library = folder.open()
    let changed = try folder.text(of: "library.json")
      .replacingOccurrences(of: "Three columns", with: "Thirds")
    let file = folder.url.appending(path: "library.json")
    let held = open(folder.url.path, O_RDONLY)
    #expect(flock(held, LOCK_EX) == 0)
    Thread.detachNewThread {
      Thread.sleep(forTimeInterval: 0.2)
      try? Data(changed.utf8).write(to: file, options: .atomic)
      close(held)
    }

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
  }
}
