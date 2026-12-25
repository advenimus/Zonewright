import Foundation
import Testing
import ZoneModel

private func fractions(_ layout: Layout) -> [[Double]] {
  layout.zones.map { [$0.bounds.x, $0.bounds.y, $0.bounds.width, $0.bounds.height] }
}

private func read(_ data: Data) throws -> [Layout] {
  guard case .layouts(let layouts) = try ImportedFile(data) else {
    Issue.record("not read as layouts")
    return []
  }
  return layouts
}

private func custom(_ layouts: String...) -> Data {
  Data(#"{"custom-layouts":[\#(layouts.joined(separator: ","))]}"#.utf8)
}

private func canvas(
  name: String = "A", width: Int = 1000, height: Int = 1000,
  zones: String = #"{"X":0,"Y":0,"width":500,"height":500}"#
) -> String {
  #"""
  {"name":"\#(name)","type":"canvas",
   "info":{"ref-width":\#(width),"ref-height":\#(height),"zones":[\#(zones)]}}
  """#
}

private func grid(
  rows: Int = 2, columns: Int = 2, rowShares: String = "[5000,5000]",
  columnShares: String = "[5000,5000]", map: String = "[[0,1],[2,3]]"
) -> String {
  #"""
  {"name":"G","type":"grid",
   "info":{"rows":\#(rows),"columns":\#(columns),"rows-percentage":\#(rowShares),
   "columns-percentage":\#(columnShares),"cell-child-map":\#(map)}}
  """#
}

@Suite("FancyZones custom layouts")
struct FancyZonesImportTests {
  @Test("canvas and grid layouts are read, their zones as parts of the display")
  func reads() throws {
    let file = try #require(
      Bundle.module.url(
        forResource: "fancyzones-custom-layouts", withExtension: "json",
        subdirectory: "Fixtures"))

    let layouts = try read(try Data(contentsOf: file))

    #expect(layouts.map(\.name) == ["Desk", "Wide"])
    #expect(fractions(layouts[0]) == [[0, 0, 0.5, 1], [0.5, 0.5, 0.5, 0.5]])
    #expect(
      fractions(layouts[1])
        == [[0, 0, 0.25, 0.5], [0.25, 0, 0.5, 1], [0.75, 0, 0.25, 1], [0, 0.5, 0.25, 0.5]])
  }

  @Test("a canvas zone that sticks out of its display is cut at the edge")
  func clips() throws {
    let zones =
      #"{"X":-100,"Y":750,"width":600,"height":500},{"X":700,"Y":-50,"width":600,"height":300}"#

    let layouts = try read(custom(canvas(zones: zones)))

    #expect(fractions(layouts[0]) == [[0, 0.75, 0.5, 0.25], [0.7, 0, 0.3, 0.25]])
  }

  @Test(
    "a layout that makes no sense is refused",
    arguments: [
      canvas(width: 0),
      canvas(zones: #"{"X":1200,"Y":0,"width":100,"height":100}"#),
      canvas(zones: #"{"X":0,"Y":0,"width":-5,"height":100}"#),
      grid(rows: 0, rowShares: "[]", map: "[]"),
      grid(rows: 1_000_000),
      grid(rowShares: "[10000]"),
      grid(columnShares: "[10000,0]"),
      grid(columnShares: "[9223372036854775807,9223372036854775807]"),
      grid(map: "[[0,1]]"),
      grid(map: "[[0],[1]]"),
      // A zone that is not a rectangle.
      grid(map: "[[0,0],[0,1]]"),
      // Zone 1 is missing.
      grid(map: "[[0,0],[2,2]]"),
      grid(map: "[[-1,0],[1,2]]"),
      #"{"name":"A","type":"spiral","info":{}}"#,
      #"{"name":" ","type":"canvas","info":{"ref-width":1,"ref-height":1,"zones":[]}}"#,
    ])
  func refusesNonsense(layout: String) {
    #expect(throws: LayoutFileError.damaged) { try ImportedFile(custom(layout)) }
  }

  @Test("the limits of layout files hold")
  func limits() {
    let one = #"{"X":0,"Y":0,"width":1,"height":1}"#
    let manyZones = Array(repeating: one, count: 101).joined(separator: ",")
    let manyLayouts = Array(repeating: canvas(), count: 101).joined(separator: ",")
    let longName = String(repeating: "a", count: 201)

    #expect(throws: LayoutFileError.tooManyZones) {
      try ImportedFile(custom(canvas(zones: manyZones)))
    }
    #expect(throws: LayoutFileError.tooManyLayouts) { try ImportedFile(custom(manyLayouts)) }
    #expect(throws: LayoutFileError.nameTooLong) {
      try ImportedFile(custom(canvas(name: longName)))
    }
    #expect(throws: LayoutFileError.tooLarge) {
      try ImportedFile(Data(count: LayoutFile.maximumBytes + 1))
    }
  }

  @Test("a file with no custom layouts says so")
  func empty() {
    #expect(throws: LayoutFileError.noLayouts) { try ImportedFile(custom()) }
  }

  @Test("our own files are read as before, and other JSON is not taken")
  func otherFiles() throws {
    let ours = try LayoutFile.data(for: [Layout.halves])

    #expect(try read(ours).map(\.name) == ["Halves"])
    #expect(throws: LayoutFileError.notLayoutFile) { try ImportedFile(Data(#"{"a":1}"#.utf8)) }
  }
}
