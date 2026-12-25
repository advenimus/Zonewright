import Foundation
import Testing
import ZoneModel

/// What a layout file carries of a layout: everything but the ids.
private struct Content: Equatable {
  struct ZoneContent: Equatable {
    let name: String?
    let x: Double
    let y: Double
    let width: Double
    let height: Double
  }

  let name: String
  let zones: [ZoneContent]

  init(_ name: String, _ zones: [ZoneContent]) {
    self.name = name
    self.zones = zones
  }

  init(_ layout: Layout) {
    name = layout.name
    zones = layout.zones.map {
      ZoneContent(
        name: $0.name, x: $0.bounds.x, y: $0.bounds.y, width: $0.bounds.width,
        height: $0.bounds.height)
    }
  }
}

@Suite("Layout files")
struct LayoutFileTests {
  @Test("a written file reads back with the same names, places and order, under new ids")
  func roundTrips() throws {
    let thirds = try Layout(
      name: "Thirds", zones: LayoutTemplate.threeByThree.zones())
    let named = try Layout(
      name: "Écrire ✍️",
      zones: [
        Zone(
          name: "Draft", bounds: FractionalRect(x: 1.0 / 7, y: 0.1, width: 0.2, height: 0.7))
      ])

    let data = try LayoutFile.data(for: [thirds, named])
    let read = try LayoutFile.layouts(in: data)

    #expect(read.map(Content.init) == [Content(thirds), Content(named)])
    #expect(read.map(\.id) != [thirds.id, named.id])
    #expect(try LayoutFile.data(for: read) == data)
  }

  @Test("the sample file reads as the layouts written in it")
  func readsTheSample() throws {
    let url = try #require(
      Bundle.module.url(
        forResource: "sample", withExtension: "zonewrightlayouts", subdirectory: "Fixtures"))

    let read = try LayoutFile.layouts(in: Data(contentsOf: url))

    #expect(
      read.map(Content.init) == [
        Content(
          "Writing",
          [
            .init(name: "Draft", x: 0, y: 0, width: 0.625, height: 1),
            .init(name: nil, x: 0.625, y: 0, width: 0.375, height: 0.5),
            .init(name: nil, x: 0.625, y: 0.5, width: 0.375, height: 0.5),
          ]),
        Content("Empty", []),
      ])
  }

  @Test("names lose what is not seen but breaks lines or turns text around")
  func cleansNames() throws {
    let file = #"""
      {"format":"zonewright-layouts","version":1,"layouts":[{"name":"Wri\u202Eti\nng\u0007","zones":[
      {"name":"\u2066Dra\u2028ft 👩‍💻\u2069","x":0,"y":0,"width":1,"height":1},
      {"name":"\u200F\r\n","x":0,"y":0,"width":1,"height":1}]}]}
      """#

    let read = try LayoutFile.layouts(in: Data(file.utf8))

    #expect(read.map(\.name) == ["Writing"])
    #expect(read[0].zones.map(\.name) == ["Draft 👩‍💻", nil])
  }

  @Test("no id and nothing about displays is written")
  func keepsLocalThingsOut() throws {
    let data = try LayoutFile.data(for: [Layout.halves])

    let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    let layout = try #require((file["layouts"] as? [[String: Any]])?.first)
    let zone = try #require((layout["zones"] as? [[String: Any]])?.first)
    #expect(Set(file.keys) == ["format", "version", "layouts"])
    #expect(Set(layout.keys) == ["name", "zones"])
    #expect(Set(zone.keys) == ["x", "y", "width", "height"])
  }
}

@Suite("Refused layout files")
struct RefusedLayoutFileTests {
  private func file(
    layouts: String, format: String = "zonewright-layouts", version: String = "1"
  ) -> Data {
    Data(#"{"format":"\#(format)","version":\#(version),"layouts":\#(layouts)}"#.utf8)
  }

  private func layout(name: String = "One", zones: Int = 1) -> String {
    let zone = #"{"x":0,"y":0,"width":1,"height":1}"#
    let all = Array(repeating: zone, count: zones).joined(separator: ",")
    return #"{"name":"\#(name)","zones":[\#(all)]}"#
  }

  private func layouts(_ count: Int) -> String {
    "[" + Array(repeating: layout(), count: count).joined(separator: ",") + "]"
  }

  private func expectRefused(_ data: Data, as error: LayoutFileError) {
    #expect(throws: error) { try LayoutFile.layouts(in: data) }
  }

  @Test(
    "what is not a Zonewright file is named as such",
    arguments: [
      "", "not json", "[1, 2]", "{}", #"{"version":1,"layouts":[]}"#,
      #"{"format":"fancyzones","version":1,"layouts":[]}"#,
    ])
  func refusesOtherFiles(text: String) {
    expectRefused(Data(text.utf8), as: .notLayoutFile)
  }

  @Test("a newer version is refused, whatever else it holds")
  func refusesANewerVersion() {
    expectRefused(file(layouts: #"{"new":"shape"}"#, version: "2"), as: .newerVersion)
  }

  @Test(
    "a Zonewright file that cannot be read in full is damaged",
    arguments: [
      // No layout at all.
      "[]",
      // Not a list.
      "7",
      // A zone that goes past the display.
      #"[{"name":"A","zones":[{"x":0.5,"y":0,"width":0.6,"height":1}]}]"#,
      // A zone with no size.
      #"[{"name":"A","zones":[{"x":0,"y":0,"width":0,"height":1}]}]"#,
      // A zone missing a side.
      #"[{"name":"A","zones":[{"x":0,"y":0,"width":1}]}]"#,
      // A number too large to hold.
      #"[{"name":"A","zones":[{"x":0,"y":0,"width":1e999,"height":1}]}]"#,
      // A layout without a name.
      #"[{"name":"  ","zones":[]}]"#,
      // A layout whose name shows nothing.
      #"[{"name":"\u202E\n","zones":[]}]"#,
    ])
  func refusesDamagedFiles(layouts: String) {
    expectRefused(file(layouts: layouts), as: .damaged)
  }

  @Test("a version that never was, and a file cut off part way, are damaged")
  func refusesBrokenFiles() throws {
    let whole = try LayoutFile.data(for: [Layout.halves])

    expectRefused(file(layouts: layouts(1), version: "0"), as: .damaged)
    expectRefused(file(layouts: layouts(1), version: #""one""#), as: .damaged)
    expectRefused(whole.prefix(whole.count / 2), as: .damaged)
  }

  @Test("up to 100 layouts are read, and no more")
  func limitsLayouts() throws {
    #expect(try LayoutFile.layouts(in: file(layouts: layouts(100))).count == 100)
    expectRefused(file(layouts: layouts(101)), as: .tooManyLayouts)
  }

  @Test("up to 100 zones in a layout are read, and no more")
  func limitsZones() throws {
    let most = try LayoutFile.layouts(in: file(layouts: "[\(layout(zones: 100))]"))

    #expect(most[0].zones.count == 100)
    expectRefused(file(layouts: "[\(layout(zones: 101))]"), as: .tooManyZones)
  }

  @Test("names of layouts and zones may be 200 characters long, and no longer")
  func limitsNames() throws {
    let longest = String(repeating: "a", count: 200)
    let zone = #"[{"name":"A","zones":[{"name":"\#(longest)a","x":0,"y":0,"width":1,"height":1}]}]"#

    #expect(
      try LayoutFile.layouts(in: file(layouts: "[\(layout(name: longest))]"))[0].name == longest)
    expectRefused(file(layouts: "[\(layout(name: longest + "a"))]"), as: .nameTooLong)
    expectRefused(file(layouts: zone), as: .nameTooLong)
  }

  @Test("a file over 2 MiB is refused before it is read")
  func limitsSize() {
    let padding = Data(repeating: UInt8(ascii: " "), count: 2 * 1024 * 1024)

    expectRefused(file(layouts: layouts(1)) + padding, as: .tooLarge)
  }

  @Test("nothing is written that could not be read back")
  func writesOnlyWhatReads() throws {
    let long = try Layout(name: String(repeating: "a", count: 201), zones: [])
    let many = Array(repeating: Layout.halves, count: 101)

    #expect(throws: LayoutFileError.nameTooLong) { try LayoutFile.data(for: [long]) }
    #expect(throws: LayoutFileError.tooManyLayouts) { try LayoutFile.data(for: many) }
  }
}
