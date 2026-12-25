import Foundation
import Library
import Testing
import ZoneModel

@Suite("Saving an edited layout")
@MainActor
struct LayoutSavingTests {
  private let folder = LibraryFolder()

  private func edited(_ layout: ZoneModel.Layout) throws -> ZoneModel.Layout {
    let whole = Zone(name: "All", bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    return try ZoneModel.Layout(id: layout.id, name: layout.name, zones: [whole])
  }

  @Test("an edited layout takes the place of the one saved, in its place in the order")
  func updates() throws {
    let library = folder.open()
    var changes = 0
    library.onChange { changes += 1 }
    let halves = try edited(Layout.halves)

    try library.update(halves)

    #expect(library.layouts == [Layout.threeColumns, halves, Layout.mainAndSidebar])
    #expect(folder.open().layouts == library.layouts)
    #expect(changes == 1)
  }

  @Test("an update that changes nothing writes nothing")
  func skipsNoChange() throws {
    let library = folder.open()
    var changes = 0
    library.onChange { changes += 1 }
    let before = try folder.text(of: "library.json")
    folder.now += 60

    try library.update(Layout.halves)

    #expect(try folder.text(of: "library.json") == before)
    #expect(changes == 0)
  }

  @Test("a layout that was deleted meanwhile is not brought back")
  func refusesADeletedLayout() throws {
    let library = folder.open()
    let halves = try edited(Layout.halves)
    try library.delete(Layout.halves.id)

    #expect(throws: LibraryError.noSuchLayout) { try library.update(halves) }
    #expect(folder.open().layouts == [Layout.threeColumns, Layout.mainAndSidebar])
  }

  @Test("an edit to a file from a newer version is refused")
  func refusesReadOnly() throws {
    try folder.write(#"{"schema":2,"records":[]}"#, to: "library.json")
    let library = folder.open()

    #expect(throws: LibraryError.readOnly) { try library.update(try edited(Layout.halves)) }
    #expect(library.layouts == Layout.starting)
  }
}
