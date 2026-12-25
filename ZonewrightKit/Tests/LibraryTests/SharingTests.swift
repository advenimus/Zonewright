import Foundation
import Library
import Testing
import ZoneModel

@Suite("Adding layouts from a file")
@MainActor
struct SharingTests {
  private let folder = LibraryFolder()

  private func layout(_ name: String) throws -> Layout {
    let zone = Zone(name: "All", bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    return try Layout(name: name, zones: [zone])
  }

  @Test("they go to the end in their order and are saved")
  func adds() throws {
    let library = folder.open()
    let shared = [try layout("Writing"), try layout("Video")]

    let ids = try library.add(copiesOf: shared)

    #expect(
      library.layouts.map(\.name)
        == ["Three columns", "Halves", "Main and sidebar", "Writing", "Video"])
    #expect(library.layouts.suffix(2).map(\.id) == ids)
    #expect(library.layouts.last?.zones.map(\.name) == ["All"])
    #expect(folder.open().layouts == library.layouts)
  }

  @Test("a name in use gets a number, so nothing is overwritten")
  func renamesWhatClashes() throws {
    let library = folder.open()
    let shared = [try layout("Halves"), try layout(" Work "), try layout("Work")]

    #expect(library.names(forAdding: shared) == ["Halves 2", "Work", "Work 2"])
    try library.add(copiesOf: shared)

    #expect(
      library.layouts.map(\.name)
        == ["Three columns", "Halves", "Main and sidebar", "Halves 2", "Work", "Work 2"])
    #expect(library.layouts[1] == Layout.halves)
  }

  @Test("adding the same ones again makes new layouts with ids of their own")
  func neverReusesIds() throws {
    let library = folder.open()
    let shared = [Layout.halves]

    try library.add(copiesOf: shared)
    try library.add(copiesOf: shared)

    #expect(
      library.layouts.map(\.name)
        == ["Three columns", "Halves", "Main and sidebar", "Halves 2", "Halves 3"])
    #expect(Set(library.layouts.map(\.id)).count == 5)
    let zoneIDs = library.layouts.flatMap(\.zones).map(\.id)
    #expect(Set(zoneIDs).count == zoneIDs.count)
  }

  @Test("a zone that starts a hair from the edge in a file can be saved")
  func savesATinyStart() throws {
    let library = folder.open()
    let file = #"""
      {"format":"zonewright-layouts","version":1,"layouts":[{"name":"Hair","zones":[
      {"x":1e-200,"y":0,"width":0.5,"height":1}]}]}
      """#

    try library.add(copiesOf: LayoutFile.layouts(in: Data(file.utf8)))

    #expect(folder.open().layouts.last?.zones.map(\.bounds.x) == [0])
  }

  @Test("none is added when the layouts cannot be changed")
  func addsNothingWhenReadOnly() throws {
    try folder.write(#"{"schema":2,"records":[]}"#, to: "library.json")
    let library = folder.open()
    let before = library.layouts

    #expect(throws: LibraryError.readOnly) { try library.add(copiesOf: [try layout("New")]) }

    #expect(library.layouts == before)
  }
}

@Suite("Layout files on disk")
@MainActor
struct LayoutFileDiskTests {
  private let folder = LibraryFolder()

  private var file: URL { folder.url.appending(path: "shared.zonewrightlayouts") }

  @Test("what is written there reads back")
  func writesAndReads() throws {
    try folder.write("", to: "shared.zonewrightlayouts")

    try LayoutFile.write([Layout.halves], to: file)
    let read = try layouts(at: file)

    #expect(read.map(\.name) == ["Halves"])
    #expect(read[0].zones.map(\.bounds) == Layout.halves.zones.map(\.bounds))
  }

  private func layouts(at url: URL) throws -> [Layout] {
    guard case .layouts(let layouts) = try ImportedFile(contentsOf: url) else { return [] }
    return layouts
  }

  @Test("a file that is not there, or is a folder, cannot be read")
  func refusesWhatIsNotAFile() throws {
    try folder.write("", to: "other")

    #expect(throws: LayoutFileError.unreadable) { try ImportedFile(contentsOf: file) }
    #expect(throws: LayoutFileError.unreadable) { try ImportedFile(contentsOf: folder.url) }
  }

  @Test("a file too large is refused")
  func refusesALargeFile() throws {
    try folder.write(
      String(repeating: " ", count: 2 * 1024 * 1024 + 1), to: "shared.zonewrightlayouts")

    #expect(throws: LayoutFileError.tooLarge) { try ImportedFile(contentsOf: file) }
  }

  @Test("writing into a folder that is not there says so")
  func saysWhenItCannotWrite() {
    #expect(throws: LayoutFileError.unwritable) {
      try LayoutFile.write([Layout.halves], to: file)
    }
  }
}
