import Foundation
import Testing
import ZoneModel

private func rectangle(_ shortcuts: String) -> Data {
  Data(#"{"bundleId":"com.knollsoft.Rectangle","shortcuts":{\#(shortcuts)}}"#.utf8)
}

private func read(_ data: Data) throws -> RectangleShortcuts {
  guard case .rectangle(let shortcuts) = try ImportedFile(data) else {
    Issue.record("not read as Rectangle shortcuts")
    return RectangleShortcuts(keys: [:], unmatched: [], unusable: [])
  }
  return shortcuts
}

@Suite("Rectangle shortcuts")
struct RectangleImportTests {
  @Test("each shortcut goes to the action here that does the same, and the rest are named")
  func reads() throws {
    let file = try #require(
      Bundle.module.url(
        forResource: "rectangle-config", withExtension: "json", subdirectory: "Fixtures"))

    let shortcuts = try read(try Data(contentsOf: file))

    #expect(
      shortcuts.keys == [
        "leftHalf": KeyCombo(keyCode: 123, modifiers: [.control, .option]),
        "fill": KeyCombo(keyCode: 36, modifiers: [.control, .option]),
        "restoreLast": KeyCombo(keyCode: 51, modifiers: [.control, .command]),
        // The Fn bit that macOS adds to arrow keys is left out.
        "nextDisplay": KeyCombo(keyCode: 124, modifiers: [.control, .option, .command]),
        // A function key needs nothing held with it.
        "larger": KeyCombo(keyCode: 105, modifiers: []),
      ])
    #expect(shortcuts.unmatched == ["First two thirds", "Top left"])
    // Shift and a letter is typing, not a shortcut.
    #expect(shortcuts.unusable == ["center"])
  }

  @Test(
    "a file that makes no sense is refused",
    arguments: [
      #""leftHalf":{"keyCode":123}"#,
      #""leftHalf":{"keyCode":-1,"modifierFlags":786432}"#,
      #""leftHalf":{"keyCode":128,"modifierFlags":786432}"#,
      #""leftHalf":{"keyCode":1.5,"modifierFlags":786432}"#,
      #""leftHalf":{"keyCode":1,"modifierFlags":-1}"#,
      #""left half":{"keyCode":1,"modifierFlags":786432}"#,
      #""\#(String(repeating: "a", count: 61))":{"keyCode":1,"modifierFlags":786432}"#,
    ])
  func refusesNonsense(shortcuts: String) {
    #expect(throws: LayoutFileError.damaged) { try ImportedFile(rectangle(shortcuts)) }
  }

  @Test("too many shortcuts are refused, and none at all says so")
  func limits() {
    let many = (1...501).map { #""a\#($0)":{"keyCode":1,"modifierFlags":786432}"# }

    #expect(throws: LayoutFileError.damaged) {
      try ImportedFile(rectangle(many.joined(separator: ",")))
    }
    #expect(throws: LayoutFileError.noShortcuts) { try ImportedFile(rectangle("")) }
  }
}
