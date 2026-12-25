import Foundation
import Testing
import ZoneModel

@Suite("The written form of a layout")
struct LayoutValueTests {
  private let id = LayoutID(rawValue: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!)
  private let written = """
    {"name":"Writing","zones":[
      {"id":"22222222-2222-2222-2222-222222222222","name":"Draft","x":0,"y":0,"width":0.75,"height":1},
      {"id":"33333333-3333-3333-3333-333333333333","x":0.75,"y":0,"width":0.25,"height":1}]}
    """

  private func read(_ text: String) throws -> Layout {
    try JSONDecoder().decode(LayoutValue.self, from: Data(text.utf8)).layout(id: id)
  }

  @Test("gives a layout with its name, its zones in order, and their ids and names")
  func readsALayout() throws {
    let layout = try read(written)

    #expect(layout.id == id)
    #expect(layout.name == "Writing")
    #expect(layout.zones.map(\.name) == ["Draft", nil])
    #expect(
      layout.zones.map(\.id.rawValue.uuidString) == [
        "22222222-2222-2222-2222-222222222222", "33333333-3333-3333-3333-333333333333",
      ])
    let area = try ScreenRect(x: 0, y: 0, width: 1200, height: 800)
    #expect(
      try layout.zones.map { $0.frame(in: area) } == [
        ScreenRect(x: 0, y: 0, width: 900, height: 800),
        ScreenRect(x: 900, y: 0, width: 300, height: 800),
      ])
  }

  @Test("written again, reads back as the same layout")
  func readsBackWhatItWrites() throws {
    let layout = try read(written)

    let data = try JSONEncoder().encode(LayoutValue(layout))
    let again = try JSONDecoder().decode(LayoutValue.self, from: data).layout(id: id)

    #expect(again == layout)
  }

  @Test("is refused when a zone reaches off the display")
  func refusesAZoneOffTheDisplay() {
    let wide = written.replacingOccurrences(of: "\"width\":0.25", with: "\"width\":0.5")

    #expect(throws: GeometryError.outsideUsableArea) { try read(wide) }
  }
}
