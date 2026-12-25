import Foundation
import Library
import TestSupport
import Testing
import ZoneModel

@Suite("Sync between two Macs")
@MainActor
struct SyncTests {
  private let cloud = FakeICloud()
  private let desk = SyncedMac("desk")
  private let laptop = SyncedMac("laptop")

  private func exchange() {
    desk.sync.syncNow()
    laptop.sync.syncNow()
    cloud.deliver(among: desk.store, laptop.store)
  }

  @Test("the newer change wins, and what was deleted stays deleted")
  func newerWins() throws {
    try desk.library.rename(Layout.halves.id, to: "Older")
    laptop.folder.now += 60
    try laptop.library.rename(Layout.halves.id, to: "Newer")
    try desk.library.rename(Layout.threeColumns.id, to: "Thirds")
    try laptop.library.delete(Layout.threeColumns.id)

    exchange()

    #expect(desk.library.layouts.map(\.name) == ["Newer", "Main and sidebar"])
    #expect(laptop.library.layouts == desk.library.layouts)
    #expect(desk.folder.open().layouts == desk.library.layouts)
  }

  @Test("of two changes at the same time, both Macs keep the one from the same Mac")
  func breaksTies() throws {
    try desk.library.rename(Layout.halves.id, to: "From the desk")
    try laptop.library.rename(Layout.halves.id, to: "From the laptop")

    exchange()

    #expect(desk.library.layouts[1].name == "From the laptop")
    #expect(laptop.library.layouts == desk.library.layouts)
  }

  @Test("two copies of one Mac that made different changes at the same time still agree")
  func breaksTiesOfOneDevice() throws {
    let (one, other) = (SyncedMac("same"), SyncedMac("same"))
    try one.library.rename(Layout.halves.id, to: "A")
    try other.library.rename(Layout.halves.id, to: "B")

    one.sync.syncNow()
    other.sync.syncNow()
    cloud.deliver(among: one.store, other.store)

    #expect(one.library.layouts[1].name == "B")
    #expect(other.library.layouts == one.library.layouts)
  }

  @Test("the layouts every Mac begins with are not doubled, and not sent until they are changed")
  func keepsStartingLayoutsSingle() throws {
    exchange()
    #expect(cloud.values.isEmpty)

    try desk.library.rename(Layout.halves.id, to: "Two up")
    exchange()

    #expect(cloud.values.keys.sorted() == ["layout/5A0E0000-0000-4000-8000-000000000200"])
    #expect(laptop.library.layouts.map(\.name) == ["Three columns", "Two up", "Main and sidebar"])
  }

  @Test("everything of the kinds chosen arrives, and display profiles and Space choices stay")
  func syncsEveryKind() throws {
    let (display, space) = (DisplayID(rawValue: "desk"), SpaceID(rawValue: "space"))
    let zone = Layout.halves.zones[0].id
    let scene = try desk.library.addScene(named: "Work", windows: [])
    let rule = AppRule(app: AppID(rawValue: "org.example.app"), action: .place(zone, display))
    try desk.library.save(rule)
    try desk.library.saveShortcuts(["fill": .unbound])
    try desk.library.move(Layout.halves.id, to: 0)
    try desk.library.setFillsEmptyZones(true, for: Layout.halves.id)
    try desk.library.assign(Layout.halves.id, to: display)
    try desk.library.assign(Layout.halves.id, to: space, on: display)
    try desk.library.addProfile(named: "Office", for: [display], copyingLayoutsInUse: true)

    exchange()

    #expect(laptop.library.scenes.map(\.id) == [scene])
    #expect(laptop.library.appRules == [rule])
    #expect(laptop.library.shortcuts == ["fill": .unbound])
    #expect(laptop.library.layouts[0] == Layout.halves)
    #expect(laptop.library.fillsEmptyZones(Layout.halves.id))
    #expect(laptop.library.profiles.count == 1)
    #expect(laptop.library.ownLayout(of: space, on: display) == nil)
    #expect(
      Set(cloud.values.keys) == [
        "layoutOrder/layouts", "autoFill/5A0E0000-0000-4000-8000-000000000200",
        "savedScene/\(scene.rawValue.uuidString)", "appRule/org.example.app", "shortcut/fill",
      ])
  }

  @Test("layouts added together from a file arrive in the order of the file")
  func keepsTheOrderOfAddedLayouts() throws {
    let names = (1...8).map { "Layout \($0)" }
    try desk.library.add(copiesOf: names.map { Layout.halves.renamed($0) })

    exchange()

    #expect(
      laptop.library.layouts.map(\.name) == ["Three columns", "Halves", "Main and sidebar"] + names)
    #expect(laptop.library.layouts == desk.library.layouts)
  }

  @Test("on a Mac that joins later, layouts and scenes come in the order they were made")
  func keepsTheOrderTheyWereMade() throws {
    let names = (1...8).map { "Number \($0)" }
    for name in names {
      desk.folder.now += 60
      try desk.library.add(Layout.halves.copied(named: name))
      try desk.library.addScene(named: name, windows: [])
    }

    exchange()

    #expect(laptop.library.layouts.dropFirst(3).map(\.name) == names)
    #expect(laptop.library.scenes.map(\.name) == names)
  }

  @Test("a kind that is left out is neither sent nor taken, until it is chosen again")
  func leavesAKindOut() throws {
    desk.sync.settings.kinds.remove(.shortcuts)
    try desk.library.saveShortcuts(["fill": .unbound])
    try laptop.library.saveShortcuts(["center": .unbound])
    try laptop.library.addScene(named: "Work", windows: [])

    exchange()
    #expect(desk.library.scenes.map(\.name) == ["Work"])
    #expect(desk.library.shortcuts == ["fill": .unbound])
    #expect(laptop.library.shortcuts == ["center": .unbound])

    desk.sync.settings.kinds.insert(.shortcuts)
    cloud.deliver(among: desk.store, laptop.store)
    #expect(desk.library.shortcuts == ["fill": .unbound, "center": .unbound])
    #expect(laptop.library.shortcuts == desk.library.shortcuts)
  }

  @Test("while off, nothing is sent or taken, and turning it on brings both together")
  func mergesWhenTurnedOn() throws {
    let tablet = SyncedMac("tablet", isOn: false)
    try desk.library.addScene(named: "Work", windows: [])
    try tablet.library.addScene(named: "Home", windows: [])
    exchange()
    tablet.sync.syncNow()
    cloud.deliver(among: desk.store, tablet.store)
    #expect(tablet.sync.state == .off)
    #expect(tablet.library.scenes.map(\.name) == ["Home"])
    #expect(tablet.store.writes == 0)

    tablet.sync.settings.isOn = true
    cloud.deliver(among: desk.store, tablet.store)

    #expect(tablet.sync.state == .upToDate)
    #expect(tablet.library.scenes.map(\.name) == ["Home", "Work"])
    #expect(desk.library.scenes.map(\.name) == ["Work", "Home"])
  }

  @Test("what is chosen to sync is kept, and is off for a new person")
  func keepsSettings() {
    #expect(Preferences(defaults: MemoryDefaults()).sync == SyncSettings(isOn: false))
    desk.sync.settings.kinds = [.layouts, .appRules]

    desk.restart()

    #expect(desk.sync.settings == SyncSettings(isOn: true, kinds: [.layouts, .appRules]))
  }
}
