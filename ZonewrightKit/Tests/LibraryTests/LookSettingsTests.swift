import Foundation
import Library
import TestSupport
import Testing

@Suite("Look settings")
@MainActor
struct LookSettingsTests {
  @Test("start with no Dock icon, the system's look and accent, zone numbers and animation")
  func startsWithTheDefaults() {
    let look = Preferences(defaults: MemoryDefaults()).look

    #expect(!look.showsDockIcon)
    #expect(look.appearance == .system)
    #expect(look.accent == .system)
    #expect(look.showsZoneNumbers)
    #expect(look.animatesSnaps)
  }

  @Test("are the same after the next launch")
  func areSaved() {
    let defaults = MemoryDefaults()
    var look = LookSettings()
    look.showsDockIcon = true
    look.appearance = .dark
    look.accent = .custom(RGB(red: 18, green: 52, blue: 171))
    look.showsZoneNumbers = false
    look.animatesSnaps = false

    Preferences(defaults: defaults).look = look

    #expect(Preferences(defaults: defaults).look == look)
  }

  @Test(
    "keep an accent as a word or six hex digits",
    arguments: [
      (AccentChoice.system, "system"), (.preset(.pink), "pink"),
      (.custom(RGB(red: 0, green: 128, blue: 255)), "#0080FF"),
    ])
  func keepsTheAccent(accent: AccentChoice, stored: String) {
    #expect(accent.stored == stored)
    #expect(AccentChoice(stored: stored) == accent)
  }

  @Test(
    "fall back to the system's choice for anything saved that makes no sense",
    arguments: ["teal", "#12345", "#1234567", "#+12345", "#GG0000", "112233", ""])
  func ignoresDamage(saved: String) {
    let defaults = MemoryDefaults()
    defaults.set(saved as Any, forKey: "accentColor")
    defaults.set("sepia" as Any, forKey: "appearance")
    defaults.set("yes" as Any, forKey: "showsDockIcon")

    #expect(Preferences(defaults: defaults).look == LookSettings())
  }

  @Test(
    "put dark text only on a light accent",
    arguments: [
      (RGB(red: 255, green: 255, blue: 255), true), (AccentPreset.yellow.color, true),
      (AccentPreset.blue.color, false), (AccentPreset.orange.color, false),
      (RGB(red: 0, green: 0, blue: 0), false),
    ])
  func choosesTheTextOnAnAccent(color: RGB, isLight: Bool) {
    #expect(color.isLight == isLight)
  }

  @Test("never animate while Reduce Motion is on, or once animation is turned off")
  func animates() {
    var look = LookSettings()
    #expect(look.animates(reducingMotion: false))
    #expect(!look.animates(reducingMotion: true))
    look.animatesSnaps = false
    #expect(!look.animates(reducingMotion: false))
  }

  @Test("the tour has not been taken until it has been shown")
  func keepsTheTour() {
    let defaults = MemoryDefaults()
    #expect(!Preferences(defaults: defaults).hasSeenTour)

    Preferences(defaults: defaults).hasSeenTour = true

    #expect(Preferences(defaults: defaults).hasSeenTour)
  }
}
