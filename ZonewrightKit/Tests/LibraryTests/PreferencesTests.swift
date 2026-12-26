import Foundation
import Library
import TestSupport
import Testing
import ZoneModel

@Suite("Simple settings")
@MainActor
struct PreferencesTests {
  @Test("name this Mac the same way from one launch to the next")
  func keepsTheDeviceID() {
    let defaults = MemoryDefaults()

    let first = Preferences(defaults: defaults).deviceID

    #expect(UUID(uuidString: first) != nil)
    #expect(Preferences(defaults: defaults).deviceID == first)
    #expect(Preferences(defaults: MemoryDefaults()).deviceID != first)
  }

  @Test("dragging windows by any part is off until keys are chosen, and can be turned off again")
  func keepsTheDragChord() {
    let defaults = MemoryDefaults()
    let preferences = Preferences(defaults: defaults)
    #expect(preferences.dragChord == nil)

    for chord in DragChord.allCases {
      preferences.dragChord = chord
      #expect(Preferences(defaults: defaults).dragChord == chord)
    }
    preferences.dragChord = nil
    #expect(Preferences(defaults: defaults).dragChord == nil)
  }

  @Test("keys of a newer version that are not known here count as off")
  func ignoresAnUnknownDragChord() {
    let defaults = MemoryDefaults()
    defaults.set("shiftOption", forKey: "dragChord")

    #expect(Preferences(defaults: defaults).dragChord == nil)
  }

  @Test("the green button picker is on until it is turned off, and can be turned on again")
  func keepsTheGreenButtonPicker() {
    let defaults = MemoryDefaults()
    let preferences = Preferences(defaults: defaults)
    #expect(preferences.offersZonesOnGreenButton)

    preferences.offersZonesOnGreenButton = false
    #expect(!Preferences(defaults: defaults).offersZonesOnGreenButton)
    preferences.offersZonesOnGreenButton = true
    #expect(Preferences(defaults: defaults).offersZonesOnGreenButton)
  }
}

extension PreferencesTests {
  @Test("holding the snap key shows nothing until it is turned on, after half a second")
  func keepsHoldPreview() {
    let defaults = MemoryDefaults()
    let preferences = Preferences(defaults: defaults)
    #expect(preferences.holdPreview == HoldPreview(isOn: false, delay: 0.5))

    preferences.holdPreview = HoldPreview(isOn: true, delay: 1.2)
    #expect(Preferences(defaults: defaults).holdPreview == HoldPreview(isOn: true, delay: 1.2))
  }

  @Test(
    "a delay stays between 0.2 and 1.5 seconds",
    arguments: [(0.0, 0.2), (9.0, 1.5), (Double.nan, 0.5)])
  func limitsTheDelay(given: Double, kept: Double) {
    var holdPreview = HoldPreview(isOn: true, delay: given)
    #expect(holdPreview.delay == kept)
    holdPreview.delay = 1
    holdPreview.delay = given
    #expect(holdPreview.delay == kept)
  }

  @Test("Focus Mode is off at first and dims by 45 percent, and both are kept")
  func keepsFocusMode() {
    let defaults = MemoryDefaults()
    let preferences = Preferences(defaults: defaults)
    #expect(preferences.focusMode == FocusMode(isOn: false, strength: 0.45))

    preferences.focusMode = FocusMode(isOn: true, strength: 0.6)
    #expect(Preferences(defaults: defaults).focusMode == FocusMode(isOn: true, strength: 0.6))
  }

  @Test(
    "dimming stays between 15 and 85 percent",
    arguments: [(0.0, 0.15), (1.0, 0.85), (Double.nan, 0.45)])
  func limitsTheDimming(given: Double, kept: Double) {
    var focusMode = FocusMode(isOn: true, strength: given)
    #expect(focusMode.strength == kept)
    focusMode.strength = 0.5
    focusMode.strength = given
    #expect(focusMode.strength == kept)
  }
}

@Suite("Which keys the default shortcuts use")
@MainActor
struct DefaultShortcutSetSettingTests {
  @Test("are Control Option until another set is chosen, which is kept")
  func keepsTheSet() {
    let defaults = MemoryDefaults()
    #expect(Preferences(defaults: defaults).defaultShortcutSet == .controlOption)

    Preferences(defaults: defaults).defaultShortcutSet = .controlCommand

    #expect(Preferences(defaults: defaults).defaultShortcutSet == .controlCommand)
  }

  @Test("are Control Option when what is saved names no set")
  func ignoresDamage() {
    let defaults = MemoryDefaults()
    defaults.set("hyper", forKey: "defaultShortcutSet")

    #expect(Preferences(defaults: defaults).defaultShortcutSet == .controlOption)
  }
}

@Suite("Snap settings")
@MainActor
struct SnapSettingsTests {
  @Test("start with Shift and Control, the switches on, 85 percent and no gap or margin")
  func startsWithTheDefaults() {
    let settings = Preferences(defaults: MemoryDefaults()).snapSettings

    #expect(settings.snapKey == .shift)
    #expect(settings.spanKey == .control)
    #expect(settings.snapsAtEdges)
    #expect(settings.restoresSize)
    #expect(settings.showsDividers)
    #expect(settings.highlightOpacity == 0.85)
    #expect(settings.spacing.gap == 0)
    #expect(settings.spacing.margin == 0)
    #expect(settings.ticks)
  }

  @Test("are the same after the next launch")
  func areSaved() {
    let defaults = MemoryDefaults()
    var settings = SnapSettings()
    settings.snapKey = .function
    settings.spanKey = .command
    settings.snapsAtEdges = false
    settings.restoresSize = false
    settings.showsDividers = false
    settings.highlightOpacity = 0.4
    settings.spacing = Spacing(gap: 12, margin: 7)
    settings.ticks = false

    Preferences(defaults: defaults).snapSettings = settings

    #expect(Preferences(defaults: defaults).snapSettings == settings)
    #expect(settings != SnapSettings())
  }

  @Test("swap the two keys when one is given the other's")
  func swapsTheKeys() {
    var settings = SnapSettings()

    settings.snapKey = .control
    #expect(settings.snapKey == .control)
    #expect(settings.spanKey == .shift)

    settings.spanKey = .control
    #expect(settings.snapKey == .shift)
    #expect(settings.spanKey == .control)

    settings.spanKey = .option
    #expect(settings.snapKey == .shift)
    #expect(settings.spanKey == .option)
  }

  @Test("keep the opacity from 30 to 100 percent, and gap and margin whole from 0 to 40")
  func staysInRange() {
    var settings = SnapSettings()

    settings.highlightOpacity = 0.1
    #expect(settings.highlightOpacity == 0.3)
    settings.highlightOpacity = 1.5
    #expect(settings.highlightOpacity == 1)
    settings.highlightOpacity = .nan
    #expect(settings.highlightOpacity == 0.85)
    #expect(Spacing(gap: -3, margin: 41) == Spacing(gap: 0, margin: 40))
    #expect(Spacing(gap: 9.6, margin: .infinity) == Spacing(gap: 10, margin: 0))
  }

  @Test("fall back to the usual choice for anything saved that makes no sense")
  func ignoresDamage() {
    let defaults = MemoryDefaults()
    defaults.set("control" as Any, forKey: "snapKey")
    defaults.set("control" as Any, forKey: "spanKey")
    defaults.set("wide" as Any, forKey: "gap")
    defaults.set(90 as Any, forKey: "margin")

    let settings = Preferences(defaults: defaults).snapSettings

    #expect(settings.snapKey == .shift)
    #expect(settings.spanKey == .control)
    #expect(settings.spacing == Spacing(gap: 0, margin: 40))
  }
}

extension PreferencesTests {
  @Test("switch profiles with the displays until that is turned off")
  func switchesProfiles() {
    let defaults = MemoryDefaults()
    #expect(Preferences(defaults: defaults).switchesProfiles)

    Preferences(defaults: defaults).switchesProfiles = false

    #expect(!Preferences(defaults: defaults).switchesProfiles)
  }

  @Test("keep links from running actions until that is turned on")
  func keepsLinkActions() {
    let defaults = MemoryDefaults()
    #expect(!Preferences(defaults: defaults).runsLinkActions)

    Preferences(defaults: defaults).runsLinkActions = true

    #expect(Preferences(defaults: defaults).runsLinkActions)
  }

  @Test("use the layouts of Spaces, and show their names, until each is turned off")
  func usesSpaceLayouts() {
    let defaults = MemoryDefaults()
    #expect(Preferences(defaults: defaults).usesSpaceLayouts)
    #expect(Preferences(defaults: defaults).showsLayoutNames)

    Preferences(defaults: defaults).usesSpaceLayouts = false

    #expect(!Preferences(defaults: defaults).usesSpaceLayouts)
    #expect(Preferences(defaults: defaults).showsLayoutNames)
    Preferences(defaults: defaults).showsLayoutNames = false
    #expect(!Preferences(defaults: defaults).showsLayoutNames)
  }
}
