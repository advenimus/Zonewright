import Foundation
import Library
import Testing
import ZoneModel

/// The fixtures are files as version 1 of the schema wrote them. Every later build must read them.
@Suite("A library saved with schema 1")
@MainActor
struct SchemaOneTests {
  private let folder = LibraryFolder()

  @Test("loads its layouts in their order, and what each display uses")
  func loads() throws {
    try FileManager.default.createDirectory(at: folder.url, withIntermediateDirectories: true)
    for name in ["library.json", "machine.json"] {
      let file = try #require(
        Bundle.module.url(forResource: "Fixtures/schema-1/\(name)", withExtension: nil))
      try FileManager.default.copyItem(at: file, to: folder.url.appending(path: name))
    }

    let library = folder.open()

    #expect(library.notices.isEmpty)
    #expect(!library.isReadOnly)
    #expect(library.layouts.map(\.name) == ["Writing", "Halves"])
    #expect(library.layouts[0].zones.map(\.name) == ["Draft", nil])
    let area = try ScreenRect(x: 0, y: 0, width: 1200, height: 800)
    #expect(
      try library.layouts[0].zones.map { $0.frame(in: area) } == [
        ScreenRect(x: 0, y: 0, width: 800, height: 800),
        ScreenRect(x: 800, y: 400, width: 400, height: 400),
      ])
    let display = DisplayID(rawValue: "37D8832A-2D66-02CA-B9F7-8F30A301B230")
    #expect(library.layout(for: display).name == "Halves")
  }
}
