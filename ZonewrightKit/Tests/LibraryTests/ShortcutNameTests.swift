import Foundation
import Library
import Testing
import ZoneModel

@Suite("Shortcut names of scenes and display profiles")
struct ShortcutNameTests {
  @Test("say which one it is, and hold no dots")
  func nameTheRecord() throws {
    let id = try #require(UUID(uuidString: "37D8832A-2D66-42CA-B9F7-8F30A301B230"))

    #expect(
      ShortcutName.restoreScene(SceneID(rawValue: id))
        == "restoreScene-37D8832A-2D66-42CA-B9F7-8F30A301B230")
    #expect(ShortcutName.activateProfile(.default) == "activateProfile-default")
  }
}
