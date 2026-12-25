import Arranging
import Library
import Testing
import ZoneModel

@Suite("What is wrong with an app rule")
@MainActor
struct AppRuleTroubleTests {
  private let library = makeLibrary(Layout.starting)
  private let mail = AppID(rawValue: "com.example.mail")
  private let main = DisplayID(rawValue: "main")

  private func troubles(
    of action: AppRule.Action, connected: Bool = true, hasNoAccess: Bool = false,
    isInstalled: Bool = true
  ) -> [AppRuleTrouble] {
    library.troubles(
      of: AppRule(app: mail, action: action), connected: connected ? [main] : [],
      hasNoAccess: hasNoAccess, isInstalled: isInstalled)
  }

  private func place() throws -> AppRule.Action {
    .place(try #require(library.layouts.first?.zones.first).id, main)
  }

  @Test("nothing, when its zone, display, app and access are there")
  func allWell() throws {
    #expect(try troubles(of: place()) == [])
    #expect(troubles(of: .ignore, connected: false) == [])
  }

  @Test("its zone is gone, which is all there is to say about the rule")
  func lostZone() {
    #expect(
      troubles(of: .place(ZoneID(), main), connected: false, hasNoAccess: true) == [.lostZone])
  }

  @Test("its display is not connected, and Zonewright has no access to the app")
  func displayAndAccess() throws {
    #expect(
      try troubles(of: place(), connected: false, hasNoAccess: true)
        == [.missingDisplay, .noAccess])
  }

  @Test("its app is not on this Mac, whatever the rule does")
  func appNotHere() {
    #expect(troubles(of: .ignore, isInstalled: false) == [.appNotHere])
    #expect(troubles(of: .place(ZoneID(), main), isInstalled: false) == [.appNotHere, .lostZone])
  }
}
