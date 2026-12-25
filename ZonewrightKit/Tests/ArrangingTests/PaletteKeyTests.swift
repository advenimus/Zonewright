import Arranging
import DesktopKit
import DesktopSimulation
import Testing
import ZoneModel

@Suite("Snap palette keys")
@MainActor
struct PaletteKeyTests {
  /// The key codes of 1 to 9 in the number row.
  private static let numberRow: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]

  private func key(_ code: UInt16, _ typed: String? = nil, chord: Bool = false) -> PaletteKey? {
    PaletteKey(keyCode: code, typed: typed, isChord: chord)
  }

  @Test("1 to 9 are read from what is typed, or else from the place in the number row")
  func readsNumbers() {
    for (place, code) in Self.numberRow.enumerated() {
      #expect(key(code, "&") == .number(place + 1))
    }
    // The number pad.
    #expect(key(85, "3") == .number(3))
    #expect(key(29, "0") == nil)
    #expect(key(0, "a") == nil)
  }

  @Test("Escape, Return, Enter and the arrows are read by their key codes")
  func readsTheOtherKeys() {
    #expect(key(53) == .cancel)
    #expect(key(36) == .confirm)
    #expect(key(76) == .confirm)
    #expect(key(123) == .arrow(.left))
    #expect(key(124) == .arrow(.right))
    #expect(key(125) == .arrow(.down))
    #expect(key(126) == .arrow(.up))
  }

  @Test("a key held with Command, Control or Option is left alone")
  func ignoresChords() {
    #expect(key(20, "3", chord: true) == nil)
    #expect(key(53, chord: true) == nil)
  }

  @Test("a number gives its command and closes, and Escape closes without one")
  func actsOnThePalette() async throws {
    let window = WindowID(rawValue: 1)
    let display = Display(
      id: DisplayID(rawValue: "main"),
      bounds: try ScreenRect(x: 0, y: 0, width: 1500, height: 930),
      usableArea: try ScreenRect(x: 0, y: 30, width: 1500, height: 900), currentSpace: nil)
    let desktop = SimulatedDesktop(
      displays: [display],
      windows: [
        SimulatedWindow(
          id: window, app: AppID(rawValue: "com.example.editor"),
          frame: try ScreenRect(x: 100, y: 100, width: 800, height: 600))
      ],
      focusedWindow: window)
    let arranger = Arranger(desktop: desktop, layout: .threeColumns)

    _ = await arranger.perform(.showPalette)
    #expect(arranger.pressInPalette(.arrow(.right)) == nil)
    #expect(arranger.palette?.highlight == .zone(2))
    #expect(arranger.pressInPalette(.number(4)) == nil)
    #expect(arranger.palette != nil)
    let chosen = try #require(arranger.pressInPalette(.confirm))
    #expect(arranger.palette == nil)
    #expect(await arranger.perform(chosen) == .done)
    let middle = try ScreenRect(x: 500, y: 30, width: 500, height: 900)
    #expect(await desktop.frame(of: window) == middle)

    _ = await arranger.perform(.showPalette)
    #expect(arranger.pressInPalette(.number(3)) != nil)
    #expect(arranger.palette == nil)

    _ = await arranger.perform(.showPalette)
    #expect(arranger.pressInPalette(.cancel) == nil)
    #expect(arranger.palette == nil)
  }
}
