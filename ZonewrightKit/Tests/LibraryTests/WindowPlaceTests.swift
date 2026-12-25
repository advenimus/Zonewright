import Library
import TestSupport
import Testing

@Suite("The place of the window")
@MainActor
struct WindowPlaceTests {
  private let gap = SettingRow("gap", "Gap between windows")
  private let ticks = SettingRow("ticks", "Trackpad tick", isInMoreOptions: true)

  @Test("starts at the layouts, with the settings at the section on top")
  func startsAtLayouts() {
    var place = WindowPlace()
    #expect(place.page == .layouts)

    place.show(tab: .settings)
    #expect(place.page == .general)
    #expect(WindowPage.settings.first == .general)
  }

  @Test("every page but Layouts is a section of the settings, with About last")
  func listsEverySection() {
    #expect(Set(WindowPage.settings) == Set(WindowPage.allCases).subtracting([.layouts]))
    #expect(WindowPage.settings.last == .about)
  }

  @Test("the Settings tab goes back to the section it was left at")
  func goesBackToTheSection() {
    var place = WindowPlace()
    place.show(.automation)
    place.show(tab: .layouts)
    #expect(place.page.tab == .layouts)

    place.show(tab: .settings)
    #expect(place.page == .automation)
  }

  @Test("being sent to a row turns to its page and marks it, each time anew")
  func marksARow() {
    var place = WindowPlace()
    place.show(gap, on: .snapping)
    let first = place.found
    #expect(place.page == .snapping)
    #expect(first?.rowID == "gap")

    place.show(gap, on: .snapping)
    #expect(place.found?.rowID == "gap")
    #expect(place.found != first)
  }

  @Test("another page takes the mark away, and the same page keeps it")
  func dropsTheMark() {
    var place = WindowPlace()
    place.show(gap, on: .snapping)
    place.show(tab: .settings)
    #expect(place.found != nil)

    place.show(.general)
    #expect(place.found == nil)
  }

  @Test("being sent to a row in More options opens them, on its page only")
  func opensMoreOptions() {
    var place = WindowPlace()
    place.show(gap, on: .snapping)
    #expect(place.pagesShowingMore == [])

    place.show(ticks, on: .snapping)
    #expect(place.pagesShowingMore == [.snapping])

    place.setShowsMore(true, on: .general)
    place.setShowsMore(false, on: .snapping)
    #expect(place.pagesShowingMore == [.general])
  }

  @Test("the editor is open in the Layouts tab until it is closed")
  func keepsTheEditor() {
    var place = WindowPlace(page: .general)
    #expect(!place.showsEditor)

    place.showEditor()
    #expect(place.page == .layouts)
    #expect(place.showsEditor)

    place.show(tab: .settings)
    #expect(!place.showsEditor)
    place.show(tab: .layouts)
    #expect(place.showsEditor)

    place.closeEditor()
    #expect(place.page == .layouts)
    #expect(!place.showsEditor)
  }

  @Test("being sent to a row of the layouts closes the editor, which would hide it")
  func closesTheEditorForARow() {
    let layout = SettingRow("displayLayouts", "Layout for each display")
    var place = WindowPlace()
    place.showEditor()
    place.show(gap, on: .snapping)
    #expect(place.isEditing)

    place.show(layout, on: .layouts)
    #expect(!place.isEditing)

    place.showEditor()
    #expect(place.found == nil)
  }

  @Test("is the same after a restart, without the mark", arguments: WindowPage.allCases)
  func isKept(page: WindowPage) {
    let defaults = MemoryDefaults()
    let preferences = Preferences(defaults: defaults)
    #expect(preferences.windowPlace == WindowPlace())

    var place = WindowPlace()
    place.show(.automation)
    place.show(ticks, on: page)
    preferences.windowPlace = place

    let kept = Preferences(defaults: defaults).windowPlace
    #expect(kept.page == page)
    #expect(kept.section == (page == .layouts ? .automation : page))
    #expect(kept.found == nil)
  }

  @Test("a saved page that is not known here counts as none, and Layouts is no section")
  func ignoresUnknownPages() {
    let defaults = MemoryDefaults()
    defaults.set("later", forKey: "windowPage")
    defaults.set("layouts", forKey: "settingsSection")

    #expect(Preferences(defaults: defaults).windowPlace == WindowPlace())
  }

  @Test("asking for the layouts shows their page, also from the editor")
  func showsAllLayouts() {
    var place = WindowPlace()
    place.showEditor()

    place.showAllLayouts()
    #expect(place.page == .layouts)
    #expect(!place.isEditing)

    place.showEditor()
    place.show(.general)
    place.showAllLayouts()
    #expect(place.page == .layouts)
    #expect(!place.isEditing)
  }
}
