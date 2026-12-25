import Testing
import ZoneModel

@Suite("App links")
struct AppLinkTests {
  private static let listed: [(String, LinkAction)] = [
    ("zonewright://run/move-to-zone?zone=2", .moveToZone(2, display: nil)),
    ("zonewright://run/move-to-zone?display=1&zone=100", .moveToZone(100, display: "1")),
    (
      "zonewright://run/switch-layout?name=Side%20by%20side",
      .switchLayout("Side by side", display: nil)
    ),
    (
      " zonewright://run/switch-layout?name=Work&display=Studio%20Display\n",
      .switchLayout("Work", display: "Studio Display")
    ),
    ("zonewright://run/run-scene?name=Morning%0A", .runScene("Morning")),
  ]

  @Test("each listed action is read", arguments: listed)
  func readsListedActions(link: String, action: LinkAction) {
    #expect(AppLink(link) == .run(action))
  }

  @Test(
    "a link to run anything else, or with a part that is missing, repeated, unknown or out of range, is refused",
    arguments: [
      "zonewright://run/",
      "zonewright://run/quit",
      "zonewright://run/move-to-zone",
      "zonewright://run/move-to-zone/more?zone=1",
      "zonewright://run/move-to-zone?zone=0",
      "zonewright://run/move-to-zone?zone=101",
      "zonewright://run/move-to-zone?zone=-1",
      "zonewright://run/move-to-zone?zone=%2B1",
      "zonewright://run/move-to-zone?zone=two",
      "zonewright://run/move-to-zone?zone=99999999999999999999",
      "zonewright://run/move-to-zone?zone=1&zone=2",
      "zonewright://run/move-to-zone?zone=1&name=Work",
      "zonewright://run/move-to-zone?zone=1&display=",
      "zonewright://run/move-to-zone?zone=1#more",
      "zonewright://run/switch-layout",
      "zonewright://run/switch-layout?name",
      "zonewright://run/switch-layout?name=%20",
      "zonewright://run/switch-layout?name=\(String(repeating: "a", count: 201))",
      "zonewright://run/run-scene?name=Morning&display=1",
    ])
  func refusesOtherActions(link: String) {
    #expect(AppLink(link) == .refused(.badAction))
  }

  @Test("a link to run something may be 2 KB long and no longer")
  func limitsTheLength() {
    let start = "zonewright://run/run-scene?name=a&"
    let atLimit = start + String(repeating: "&", count: 2048 - start.utf8.count)

    #expect(AppLink(atLimit) != .refused(.actionTooLong))
    #expect(AppLink(atLimit + "&") == .refused(.actionTooLong))
  }

  @Test("a layout link offers its layout, or says why it cannot")
  func readsLayoutLinks() throws {
    let web = try LayoutLink.web(for: .halves)
    let app = "zonewright://layout#" + web.split(separator: "#")[1]

    guard case .addLayout(let layout) = AppLink(app) else {
      Issue.record("The layout link was not read.")
      return
    }
    #expect(layout.name == Layout.halves.name)
    #expect(AppLink("zonewright://layout#2.abc") == .refused(.layout(.newerVersion)))
  }

  @Test(
    "any other link is not known",
    arguments: ["zonewright://settings", "zonewright:run/run-scene?name=a", "https://example.com"])
  func doesNotKnowOtherLinks(link: String) {
    #expect(AppLink(link) == .refused(.notKnown))
  }
}
