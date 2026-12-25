import DesktopKit
import Foundation
import Testing
import ZoneModel

/// What the private function answers, in the form it has on macOS 27.3.
@Suite("Spaces as the window server lists them")
struct ManagedSpacesTests {
  private let desk = DisplayID(rawValue: "desk")
  private let side = DisplayID(rawValue: "side")

  private func space(_ id: String, type: Int = 0, number: Int = 4) -> [String: Any] {
    ["uuid": id, "type": type, "ManagedSpaceID": number, "id64": number]
  }

  private func entry(
    _ display: String, _ spaces: [[String: Any]], showing current: [String: Any]
  ) -> [String: Any] {
    ["Display Identifier": display, "Spaces": spaces, "Current Space": current]
  }

  @Test("each display has its own, in order, with the one showing")
  func readsEachDisplay() throws {
    let managed = try #require(
      ManagedSpaces([
        entry("desk", [space("mail"), space("code")], showing: space("code")),
        entry("side", [space("chat")], showing: space("chat")),
      ]))

    let onDesk = try #require(managed.spaces(of: desk))
    #expect(onDesk.current == SpaceID(rawValue: "code"))
    #expect(
      onDesk.all == [Space(id: SpaceID(rawValue: "mail")), Space(id: SpaceID(rawValue: "code"))])
    #expect(managed.spaces(of: side)?.current == SpaceID(rawValue: "chat"))
  }

  @Test("displays that share their Spaces all have the ones listed for the main display")
  func sharesSpaces() throws {
    let managed = try #require(
      ManagedSpaces([entry("Main", [space("mail")], showing: space("mail"))]))

    #expect(managed.spaces(of: desk)?.current == SpaceID(rawValue: "mail"))
    #expect(managed.spaces(of: side)?.current == SpaceID(rawValue: "mail"))
  }

  @Test("any other type of Space than a desktop counts as full screen")
  func tellsFullScreenApart() throws {
    let managed = try #require(
      ManagedSpaces([
        entry("desk", [space("mail"), space("film", type: 4)], showing: space("film", type: 4))
      ]))

    #expect(managed.spaces(of: desk)?.all.map(\.isFullScreen) == [false, true])
  }

  @Test("the first Space of an account can have an empty id, which is one like any other")
  func takesAnEmptyID() throws {
    let managed = try #require(
      ManagedSpaces([entry("desk", [space(""), space("mail")], showing: space(""))]))

    #expect(managed.spaces(of: desk)?.current == SpaceID(rawValue: ""))
  }

  @Test("a display whose entry is missing or has another form has none")
  func refusesOtherForms() throws {
    let unnamed: [String: Any] = ["type": 0, "ManagedSpaceID": 4]
    let managed = try #require(
      ManagedSpaces([
        entry("desk", [unnamed], showing: unnamed),
        ["Display Identifier": "side", "Spaces": "none"],
      ]))

    #expect(managed.spaces(of: desk) == nil)
    #expect(managed.spaces(of: side) == nil)
    #expect(managed.spaces(of: DisplayID(rawValue: "other")) == nil)
    #expect(ManagedSpaces("nothing") == nil)
    #expect(ManagedSpaces(nil) == nil)
  }
}
