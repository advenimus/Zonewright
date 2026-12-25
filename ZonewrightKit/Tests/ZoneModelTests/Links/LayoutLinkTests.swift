import Foundation
import Testing
import ZoneModel

/// One link and what reading it gives. The share page's tests read the same file, and both have to
/// agree on every case. A link with `padTo` is filled with "A" up to that many bytes.
private struct LinkCase: Decodable, CustomTestStringConvertible {
  struct Zone: Decodable, Equatable {
    let name: String?
    let x: Double
    let y: Double
    let width: Double
    let height: Double
  }

  struct Expected: Decodable, Equatable {
    let name: String
    let zones: [Zone]

    init(_ layout: Layout) {
      name = layout.name
      zones = layout.zones.map {
        Zone(
          name: $0.name, x: $0.bounds.x, y: $0.bounds.y, width: $0.bounds.width,
          height: $0.bounds.height)
      }
    }
  }

  let `case`: String
  let link: String
  let padTo: Int?
  let layout: Expected?
  let refused: String?

  var testDescription: String { `case` }

  var text: String {
    link + String(repeating: "A", count: max(0, (padTo ?? 0) - link.utf8.count))
  }

  static func all() throws -> [LinkCase] {
    let url = try #require(
      Bundle.module.url(forResource: "links", withExtension: "json", subdirectory: "Fixtures"))
    return try JSONDecoder().decode([LinkCase].self, from: Data(contentsOf: url))
  }
}

@Suite("Layout links")
struct LayoutLinkTests {
  private let web = "https://advenimus.github.io/Zonewright/l/#1."

  @Test(
    "a link reads as the fixture says, or is refused for its reason", arguments: try LinkCase.all())
  private func reads(_ item: LinkCase) {
    do throws(LayoutLinkError) {
      let layout = try LayoutLink.layout(in: item.text)
      #expect(LinkCase.Expected(layout) == item.layout)
    } catch {
      #expect(String(describing: error) == item.refused)
    }
  }

  @Test("a link of exactly 8 KB is still read")
  func readsUpToTheLimit() {
    let link = web + String(repeating: "A", count: 8192 - web.utf8.count)

    #expect(throws: LayoutLinkError.damaged) { try LayoutLink.layout(in: link) }
  }

  // Kept out of the shared links, as the Node that runs the page's tests lets this pass.
  @Test("a link with more packed data after its end is damaged")
  func refusesMoreAfterTheEnd() throws {
    let link = try LayoutLink.web(for: Layout.halves)

    // Enough that whole bytes are added, however the link ends.
    #expect(throws: LayoutLinkError.damaged) { try LayoutLink.layout(in: link + "AAAAAAAA") }
  }

  @Test("a made link holds only characters that need no escaping, and reads back under new ids")
  func roundTrips() throws {
    let layout = try Layout(name: "Écrire ✍️", zones: LayoutTemplate.threeByThree.zones())

    let link = try LayoutLink.web(for: layout)
    let read = try LayoutLink.layout(in: link)

    #expect(link.hasPrefix(web))
    #expect(
      link.dropFirst(web.count).allSatisfy {
        $0.isASCII && ($0.isLetter || $0.isNumber || "-_".contains($0))
      })
    #expect(LinkCase.Expected(read) == LinkCase.Expected(layout))
    #expect(read.id != layout.id)
  }

  @Test("no link is made that would be refused when read")
  func makesOnlyWhatReads() throws {
    // Random names pack badly, so 100 of them are far over 8 KB.
    let large = try Layout(
      name: "Large",
      zones: (0..<100).map { _ in
        Zone(
          name: (0..<5).map { _ in UUID().uuidString }.joined(),
          bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
      })
    let long = try Layout(name: String(repeating: "a", count: 201), zones: [])
    let zone = try FractionalRect(x: 0, y: 0, width: 1, height: 1)
    let many = try Layout(name: "Many", zones: (0..<101).map { _ in Zone(bounds: zone) })

    #expect(throws: LayoutLinkError.tooLarge) { try LayoutLink.web(for: large) }
    #expect(throws: LayoutLinkError.nameTooLong) { try LayoutLink.web(for: long) }
    #expect(throws: LayoutLinkError.tooManyZones) { try LayoutLink.web(for: many) }
  }
}
