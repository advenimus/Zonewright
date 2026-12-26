import Darwin
import Foundation
import Library
import Testing
import ZoneModel

/// Each open library stands for a running copy of the app.
@Suite("Two running copies with one folder")
@MainActor
struct TwoCopiesTests {
  private let folder = LibraryFolder()
  private let desk = DisplayID(rawValue: "desk")
  private let side = DisplayID(rawValue: "side")

  @Test("keep each other's changes, and show them after a change of their own")
  func keepBothChanges() throws {
    let (first, second) = (folder.open(), folder.open())
    var changes = 0
    second.onChange { changes += 1 }

    try first.rename(Layout.threeColumns.id, to: "Thirds")
    try second.rename(Layout.halves.id, to: "Two up")

    #expect(second.layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    #expect(folder.open().layouts == second.layouts)
    #expect(changes == 1)
  }

  @Test("keep new zones when the other renames that layout")
  func renamesTheLayoutAsSaved() throws {
    let (first, second) = (folder.open(), folder.open())
    let whole = Zone(bounds: try FractionalRect(x: 0, y: 0, width: 1, height: 1))
    let edited = try ZoneModel.Layout(id: Layout.halves.id, name: "Halves", zones: [whole])

    try first.update(edited)
    try second.rename(Layout.halves.id, to: "One")

    #expect(folder.open().layouts[1] == edited.renamed("One"))
  }

  @Test(
    "keep a new name and new zones when the other copy edits only one", arguments: [true, false])
  func keepsUnrelatedEdits(zonesFirst: Bool) throws {
    let (first, second) = (folder.open(), folder.open())
    let original = Layout.halves
    let edited = original.removingZone(original.zones[0].id)
    let renamed = original.renamed("One")

    try first.update(zonesFirst ? edited : renamed)
    try second.update(zonesFirst ? renamed : edited)

    #expect(second.layouts[1] == edited.renamed("One"))
    #expect(folder.open().layouts == second.layouts)
  }

  @Test("refuse a new rule for a zone the other copy deleted")
  func refusesRuleForDeletedZone() throws {
    let (first, second) = (folder.open(), folder.open())
    let rule = AppRule(
      app: AppID(rawValue: "org.example.editor"), action: .place(Layout.halves.zones[0].id, desk))
    try first.delete(Layout.halves.id)

    #expect(throws: LibraryError.noSuchZone) { try second.save(rule) }

    #expect(second.layouts == first.layouts)
    #expect(folder.open().appRules.isEmpty)
  }

  @Test("refuse to fill empty zones on a layout the other copy deleted")
  func refusesAutoFillForDeletedLayout() throws {
    let (first, second) = (folder.open(), folder.open())
    try first.delete(Layout.halves.id)

    #expect(throws: LibraryError.noSuchLayout) {
      try second.setFillsEmptyZones(true, for: Layout.halves.id)
    }

    #expect(second.layouts == first.layouts)
    #expect(!folder.open().placesNewWindows)
  }

  @Test("activate a profile even when the other copy was the one that switched away")
  func activatesAfterAnotherSwitch() throws {
    let first = folder.open()
    let profile = try first.addProfile(named: "Desk", for: [desk], copyingLayoutsInUse: false)
    let second = folder.open()
    try first.activate(profile)

    try second.activate(.default)

    #expect(folder.open().activeProfile == .default)
  }

  @Test("a new profile copies the display choices the other copy just saved")
  func copiesLatestAssignments() throws {
    let (first, second) = (folder.open(), folder.open())
    try first.assign(Layout.halves.id, to: desk)
    let profile = try second.addProfile(
      named: "Desk", for: [desk, side], copyingLayoutsInUse: true)

    try second.activate(profile)

    #expect(second.layout(for: desk) == Layout.halves)
    #expect(second.layout(for: side) == Layout.threeColumns)
  }

  @Test("a copied profile includes newly created layouts and the latest layout order")
  func copiesNewLayouts() throws {
    let (first, second) = (folder.open(), folder.open())
    let added = try first.duplicate(Layout.halves.id)
    try first.assign(added, to: desk)
    try first.move(Layout.mainAndSidebar.id, to: 0)

    let profile = try second.addProfile(
      named: "Desk", for: [desk, side], copyingLayoutsInUse: true)
    try second.activate(profile)

    let saved = folder.open()
    #expect(saved.layout(for: desk).id == added)
    #expect(saved.layout(for: side) == Layout.mainAndSidebar)
  }

  @Test("a display or Space cannot choose a layout another copy has deleted")
  func refusesDeletedAssignments() throws {
    let (first, second, third) = (folder.open(), folder.open(), folder.open())
    try first.delete(Layout.halves.id)
    let space = SpaceID(rawValue: "mail")

    #expect(throws: LibraryError.noSuchLayout) { try second.assign(Layout.halves.id, to: desk) }
    #expect(throws: LibraryError.noSuchLayout) {
      try third.assign(Layout.halves.id, to: space, on: desk)
    }
    #expect(!folder.open().hasLostLayout(for: desk))
    #expect(!folder.open().hasLostLayout(of: space, on: desk))
  }

  @Test("a profile cannot choose a scene another copy has deleted")
  func refusesDeletedScene() throws {
    let first = folder.open()
    let scene = try first.addScene(named: "Work", windows: [])
    let second = folder.open()
    try first.deleteScene(scene)

    #expect(throws: LibraryError.noSuchScene) { try second.setScene(scene, for: .default) }
    #expect(second.scene(scene) == nil)
  }

  @Test("keep each other's choices for displays")
  func keepBothChoices() throws {
    let (first, second) = (folder.open(), folder.open())

    try first.assign(Layout.halves.id, to: desk)
    try second.assign(Layout.mainAndSidebar.id, to: side)

    let after = folder.open()
    #expect(after.layout(for: desk) == Layout.halves)
    #expect(after.layout(for: side) == Layout.mainAndSidebar)
    #expect(second.layout(for: desk) == Layout.halves)
  }

  @Test("a change to a layout the other deleted is refused, and then it is no longer shown")
  func refusesWhatTheOtherDeleted() throws {
    let (first, second) = (folder.open(), folder.open())
    var changes = 0
    second.onChange { changes += 1 }
    try first.delete(Layout.halves.id)

    #expect(throws: LibraryError.noSuchLayout) {
      try second.rename(Layout.halves.id, to: "Two up")
    }

    #expect(second.layouts == [Layout.threeColumns, Layout.mainAndSidebar])
    #expect(changes == 1)
    try first.delete(Layout.threeColumns.id)
    #expect(throws: LibraryError.lastLayout) { try second.delete(Layout.mainAndSidebar.id) }
  }

  @Test("a file a newer version wrote meanwhile is not written over, and the person is told")
  func refusesAFileThatBecameNewer() throws {
    let library = folder.open()
    let newer = "{\"schema\":2,\"records\":[],\"more\":true}"
    try folder.write(newer, to: "library.json")

    #expect(throws: LibraryError.readOnly) {
      try library.rename(Layout.halves.id, to: "Two up")
    }

    #expect(try folder.text(of: "library.json") == newer)
    #expect(library.isReadOnly)
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .newerVersion)])
  }

  @Test("a file damaged meanwhile comes back from the last good copy, with the change in it")
  func recoversBeforeAChange() throws {
    let (first, second) = (folder.open(), folder.open())
    try first.rename(Layout.threeColumns.id, to: "Thirds")
    try folder.write("damaged", to: "library.json")

    try second.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    let setAside = folder.url.appending(path: "library.damaged-2026-12-23T042640.json")
    #expect(second.notices == [LibraryNotice(file: .layouts, problem: .restored(setAside))])
  }

  @Test("with the file and its good copy both damaged meanwhile, what was shown is saved again")
  func keepsWhatIsShownWhenBothAreDamaged() throws {
    let library = folder.open()
    try library.rename(Layout.threeColumns.id, to: "Thirds")
    try folder.write("damaged", to: "library.json")
    try folder.write("also damaged", to: "library.last-good.json")

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    let setAside = folder.url.appending(path: "library.damaged-2026-12-23T042640.json")
    #expect(library.notices == [LibraryNotice(file: .layouts, problem: .restored(setAside))])
    #expect(try folder.text(of: "library.previous-2026-12-23T042640.json") == "also damaged")
  }

  @Test("a folder removed meanwhile is made again with what was shown")
  func keepsWhatIsShownWhenAllIsGone() throws {
    let library = folder.open()
    try library.rename(Layout.threeColumns.id, to: "Thirds")
    try folder.remove("")

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
  }

  @Test("a change waits until the other is done with the folder")
  func waitsForTheOther() throws {
    let library = folder.open()
    let changed = try folder.text(of: "library.json")
      .replacingOccurrences(of: "Three columns", with: "Thirds")
    let file = folder.url.appending(path: "library.json")
    let held = open(folder.url.path, O_RDONLY)
    #expect(flock(held, LOCK_EX) == 0)
    Thread.detachNewThread {
      Thread.sleep(forTimeInterval: 0.2)
      try? Data(changed.utf8).write(to: file, options: .atomic)
      close(held)
    }

    try library.rename(Layout.halves.id, to: "Two up")

    #expect(folder.open().layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
  }
}
