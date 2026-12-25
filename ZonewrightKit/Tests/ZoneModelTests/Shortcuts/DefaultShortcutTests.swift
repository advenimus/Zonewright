import Testing
import ZoneModel

private let controlOption: KeyModifiers = [.control, .option]
private let controlCommand: KeyModifiers = [.control, .command]

@Suite("Default shortcuts")
struct DefaultShortcutTests {
  /// Virtual key codes of a Mac keyboard, written out by hand.
  private static let expected: [(String, Int, KeyModifiers)] = [
    ("moveToZone1", 18, []), ("moveToZone2", 19, []), ("moveToZone3", 20, []),
    ("moveToZone4", 21, []), ("moveToZone5", 23, []), ("moveToZone6", 22, []),
    ("moveToZone7", 26, []), ("moveToZone8", 28, []), ("moveToZone9", 25, []),
    ("stepLeft", 123, []), ("stepRight", 124, []), ("stepUp", 126, []), ("stepDown", 125, []),
    ("expandLeft", 123, .shift), ("expandRight", 124, .shift), ("expandUp", 126, .shift),
    ("expandDown", 125, .shift),
    ("previousDisplay", 123, .command), ("nextDisplay", 124, .command),
    ("fill", 3, []), ("center", 8, []), ("cycleLayout", 37, []),
    ("nextWindow", 50, []), ("previousWindow", 50, .shift),
    ("maximizeHeight", 4, []), ("maximizeWidth", 13, []), ("almostMaximize", 46, []),
    ("restoreLast", 51, []), ("larger", 24, []), ("smaller", 27, []),
    ("showPalette", 5, []), ("toggleFocusMode", 47, []),
  ]

  @Test("Control Option holds each default of the list")
  func bindsTheList() {
    for (name, key, extra) in Self.expected {
      let keys = KeyCombo(keyCode: key, modifiers: controlOption.union(extra))
      #expect(DefaultShortcutSet.controlOption.keys(for: name) == keys, "\(name)")
    }
  }

  @Test(
    "every other action starts with none",
    arguments: [
      "leftHalf", "firstThird", "shrinkLeft", "swapUp", "resetZoneSizes",
      "moveToZone1-A", "switchLayout-A",
    ])
  func leavesTheRestUnbound(name: String) {
    for set in DefaultShortcutSet.allCases {
      #expect(set.keys(for: name) == nil)
    }
  }

  @Test("Control Command holds the same keys, but for those macOS or Command would take")
  func offersControlCommand() {
    let set = DefaultShortcutSet.controlCommand
    #expect(set.keys(for: "moveToZone1") == KeyCombo(keyCode: 18, modifiers: controlCommand))
    #expect(
      set.keys(for: "expandLeft")
        == KeyCombo(keyCode: 123, modifiers: controlCommand.union(.shift)))
    // Control Command F is full screen in macOS, so fill takes Return.
    #expect(set.keys(for: "fill") == KeyCombo(keyCode: 36, modifiers: controlCommand))
    // Command is already held, so the arrows are taken by stepping.
    #expect(set.keys(for: "previousDisplay") == KeyCombo(keyCode: 33, modifiers: controlCommand))
    #expect(set.keys(for: "nextDisplay") == KeyCombo(keyCode: 30, modifiers: controlCommand))
  }

  @Test("no two actions share a default, and only one set takes the VoiceOver keys")
  func clashesWithNothing() {
    let names = Self.expected.map(\.0)
    for set in DefaultShortcutSet.allCases {
      let keys = names.compactMap { set.keys(for: $0) }
      #expect(Set(keys).count == names.count)
      #expect(keys.allSatisfy { $0.usesVoiceOverKeys == (set == .controlOption) })
    }
  }

  @Test("the name of a zone on a display says which zone and which display")
  func namesDisplayZones() throws {
    let display = DisplayID(rawValue: "37D8832A-2D66-02CA-B9F7-8F30A301B230")

    let name = ShortcutName.moveToZone(3, on: display)

    #expect(name == "moveToZone3-37D8832A-2D66-02CA-B9F7-8F30A301B230")
    let read = try #require(ShortcutName.displayZone(in: name))
    #expect(read.number == 3)
    #expect(read.display == display)
    #expect(ShortcutName.displayZone(in: ShortcutName.moveToZone(3)) == nil)
    #expect(ShortcutName.displayZone(in: "switchLayout-A") == nil)
  }

  @Test("names hold no dots")
  func holdsNoDots() {
    #expect(ShortcutName.moveToZone(1, on: DisplayID(rawValue: "a.b")) == "moveToZone1-a_b")
  }
}
