import Arranging
import Testing
import ZoneModel

@Suite("Keys of the menu bar panel")
struct PanelKeyTests {
  private func key(
    _ code: UInt16, _ typed: String? = nil, held: KeyModifiers = [], isRepeat: Bool = false
  ) -> PanelKey? {
    PanelKey(keyCode: code, typed: typed, held: held, isRepeat: isRepeat)
  }

  @Test("numbers, arrows, Return and Escape are those of the snap palette")
  func readsThePaletteKeys() {
    #expect(key(20, "3") == .number(3))
    // Where the number row types something else.
    #expect(key(20, "\"") == .number(3))
    // Arrow keys come with the function key held.
    #expect(key(123, held: .function) == .arrow(.left))
    #expect(key(36) == .confirm)
    #expect(key(53) == .cancel)
    #expect(key(0, "a") == nil)
  }

  @Test("Space presses, and Tab goes down, or up with Shift")
  func readsSpaceAndTab() {
    #expect(key(49, " ") == .confirm)
    #expect(key(48, "\t") == .arrow(.down))
    #expect(key(48, "\u{19}", held: .shift) == .arrow(.up))
    #expect(key(49, " ", held: [.control, .option]) == nil)
  }

  @Test("Command E, comma and Q are read by what they type, and only with Command alone")
  func readsCommands() {
    #expect(key(14, "e", held: .command) == .editLayouts)
    #expect(key(14, "E", held: .command) == .editLayouts)
    #expect(key(43, ",", held: .command) == .settings)
    #expect(key(12, "q", held: .command) == .quit)
    #expect(key(14, "e") == nil)
    #expect(key(12, "q", held: [.command, .control]) == nil)
    #expect(key(20, "3", held: .command) == nil)
    #expect(key(20, "3", held: [.control, .option]) == nil)
  }

  @Test("a key that is held down counts once, but for the arrows")
  func ignoresRepeats() {
    #expect(key(124, isRepeat: true) == .arrow(.right))
    #expect(key(36, isRepeat: true) == nil)
    #expect(key(20, "3", isRepeat: true) == nil)
    #expect(key(12, "q", held: .command, isRepeat: true) == nil)
  }
}
