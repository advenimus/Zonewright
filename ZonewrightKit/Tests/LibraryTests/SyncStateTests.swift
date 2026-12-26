import Foundation
import Library
import TestSupport
import Testing
import ZoneModel

@Suite("The state of sync")
@MainActor
struct SyncStateTests {
  private let cloud = FakeICloud()
  private let desk = SyncedMac("desk")

  /// Lets the exchange that follows a change by itself come to its end.
  private func settle() async {
    for _ in 0..<100 where desk.sync.state == .waiting { await Task.yield() }
  }

  @Test("a change is sent by itself, once it has settled")
  func sendsByItself() async throws {
    #expect(desk.sync.state == .upToDate)

    try desk.library.saveShortcuts(["fill": .unbound])
    try desk.library.saveShortcuts(["center": .unbound])
    #expect(desk.sync.state == .waiting)
    #expect(desk.store.entries.isEmpty)
    await settle()

    #expect(desk.sync.state == .upToDate)
    #expect(desk.store.entries.keys.sorted() == ["shortcut/center", "shortcut/fill"])
    #expect(desk.store.writes == 2)
  }

  @Test("a change that stays on this Mac, or one made while sync is off, sends nothing")
  func ignoresLocalChanges() async throws {
    try desk.library.assign(Layout.halves.id, to: DisplayID(rawValue: "desk"))
    #expect(desk.sync.state == .upToDate)

    desk.sync.settings.isOn = false
    try desk.library.saveShortcuts(["fill": .unbound])
    #expect(desk.sync.state == .off)
    await settle()

    #expect(desk.store.writes == 0)
  }

  @Test("changes that follow each other are sent once, after the last of them has settled")
  func startsTheWaitOver() async throws {
    let store = FakeCloudStore()
    let preferences = Preferences(defaults: MemoryDefaults())
    preferences.sync.isOn = true
    let folder = LibraryFolder()
    let library = folder.open(device: "desk")
    var waits: [CheckedContinuation<Void, Never>] = []
    let sync = CloudSync(library: library, cloud: store, preferences: preferences) {
      await withCheckedContinuation { waits.append($0) }
    }
    sync.start()
    let letRun = { for _ in 0..<100 { await Task.yield() } }

    try library.saveShortcuts(["fill": .unbound])
    await letRun()
    try library.saveShortcuts(["center": .unbound])
    await letRun()
    try #require(waits.count == 2)
    waits[0].resume()
    await letRun()
    #expect(store.writes == 0)
    #expect(sync.state == .waiting)

    waits[1].resume()
    await letRun()
    #expect(store.writes == 2)
    #expect(sync.state == .upToDate)
  }

  @Test("turning sync off while a change waits sends nothing")
  func stopsWaiting() async throws {
    try desk.library.saveShortcuts(["fill": .unbound])
    desk.sync.settings.isOn = false
    for _ in 0..<100 { await Task.yield() }

    #expect(desk.sync.state == .off)
    #expect(desk.store.writes == 0)
  }

  @Test("without a connection it waits, and is up to date once that is back")
  func waitsForAConnection() throws {
    desk.store.access = .offline
    desk.store.onEvent?(.changed)
    #expect(desk.sync.state == .waiting)

    desk.store.access = .ready
    desk.store.onEvent?(.changed)
    #expect(desk.sync.state == .upToDate)

    desk.store.synchronizes = false
    desk.sync.syncNow()
    #expect(desk.sync.state == .waiting)
  }

  @Test("what is written before iCloud was first read is sent again")
  func handlesTheInitialSync() throws {
    cloud.values["shortcut/center"] = Data(
      #"{"deleted":false,"device":"b","id":"center","kind":"shortcut","modified":"2026-12-01T00:00:00.000Z","value":{"unbound":true},"version":1}"#
        .utf8)
    desk.store.hasDownloaded = false
    try desk.library.saveShortcuts(["fill": .unbound])
    desk.sync.syncNow()
    #expect(desk.store.entries.isEmpty)

    cloud.deliver(among: desk.store)

    #expect(cloud.values.keys.sorted() == ["shortcut/center", "shortcut/fill"])
    #expect(desk.library.shortcuts == ["center": .unbound, "fill": .unbound])
  }

  @Test("signed out it keeps everything here, and says so")
  func signsOut() async throws {
    try desk.library.saveShortcuts(["fill": .unbound])
    desk.sync.syncNow()

    desk.store.signIn(to: nil)
    #expect(desk.sync.state == .notSignedIn)
    try desk.library.saveShortcuts(["center": .unbound])
    desk.sync.syncNow()

    #expect(desk.sync.state == .notSignedIn)
    #expect(desk.library.shortcuts == ["fill": .unbound, "center": .unbound])
    #expect(desk.store.entries.isEmpty)
  }

  @Test("with another account, what is here and what is there come together")
  func changesAccount() throws {
    let laptop = SyncedMac("laptop")
    try laptop.library.addScene(named: "Home", windows: [])
    laptop.sync.syncNow()
    cloud.deliver(among: laptop.store)
    try desk.library.addScene(named: "Work", windows: [])

    desk.store.signIn(to: cloud)
    cloud.deliver(among: desk.store, laptop.store)

    #expect(desk.library.scenes.map(\.name) == ["Work", "Home"])
    #expect(laptop.library.scenes.map(\.name) == ["Home", "Work"])
  }

  @Test("another account is not full because the one before was")
  func forgetsTheRefusalOfAnotherAccount() {
    cloud.values = fill(keys: 3)
    cloud.deliver(among: desk.store)
    desk.store.onEvent?(.storageFull)
    let other = FakeICloud()
    // It holds more than the first did, so only the change of account can tell that there is room.
    other.values = fill(keys: 5)

    desk.store.signIn(to: other)

    #expect(desk.sync.state == .upToDate)
  }

  @Test("what cannot be saved on this Mac is told, and nothing is sent")
  func tellsOfAReadOnlyLibrary() throws {
    try desk.library.saveShortcuts(["fill": .unbound])
    try desk.folder.write("{\"schema\":2,\"records\":[]}", to: "library.json")

    desk.sync.syncNow()

    #expect(desk.sync.state == .notSaved)
    #expect(desk.store.writes == 0)
  }

  // MARK: Storage full

  private func rules(_ numbers: Range<Int>) throws {
    for number in numbers {
      try desk.library.save(
        AppRule(app: AppID(rawValue: "org.example.\(number)"), action: .ignore))
      desk.folder.now += 1
    }
  }

  private func fill(keys: Int) -> [String: Data] {
    Dictionary(uniqueKeysWithValues: (0..<keys).map { ("other/\($0)", Data([1])) })
  }

  @Test("with every key taken, it says how much was not sent, and sends it when there is room")
  func tellsWhenKeysRunOut() throws {
    cloud.values = fill(keys: 1022)
    cloud.deliver(among: desk.store)
    try rules(0..<4)

    desk.sync.syncNow()

    #expect(desk.sync.state == .storageFull(unsent: 2, limit: .items))
    #expect(desk.store.entries.count == 1024)
    #expect(desk.library.appRules.count == 4)

    // What is there already can still change.
    let changed = AppRule(
      app: AppID(rawValue: "org.example.3"),
      action: .place(Layout.halves.zones[0].id, DisplayID(rawValue: "desk")))
    try desk.library.save(changed)
    desk.sync.syncNow()
    #expect(
      desk.store.entries["appRule/org.example.3"].map { String(decoding: $0, as: UTF8.self) }?
        .contains("place") == true)

    cloud.deliver(among: desk.store)
    cloud.values["other/0"] = nil
    cloud.values["other/1"] = nil
    cloud.deliver(among: desk.store)
    #expect(desk.sync.state == .upToDate)
    #expect(desk.store.entries.count == 1024)
  }

  @Test("a value that would go over the megabyte is not sent, and a smaller one still is")
  func tellsWhenBytesRunOut() throws {
    cloud.values = ["other/1": Data(count: 999_500)]
    cloud.deliver(among: desk.store)
    try desk.library.addScene(named: String(repeating: "n", count: 600), windows: [])
    try desk.library.saveShortcuts(["fill": .unbound])

    desk.sync.syncNow()

    #expect(desk.sync.state == .storageFull(unsent: 1, limit: .size))
    #expect(desk.store.entries.keys.sorted() == ["other/1", "shortcut/fill"])
  }

  private func fillCloudWithScene() throws -> SceneID {
    let scene = try desk.library.addScene(named: String(repeating: "n", count: 600), windows: [])
    desk.sync.syncNow()
    cloud.deliver(among: desk.store)
    let size = try #require(cloud.values.values.first?.count)
    cloud.values["other/1"] = Data(count: 1_000_000 - size)
    cloud.deliver(among: desk.store)
    return scene
  }

  @Test("a smaller edit makes room for a newer addition in the same sync")
  func sendsSmallerEditsFirst() throws {
    let scene = try fillCloudWithScene()

    try desk.library.renameScene(scene, to: "A")
    desk.folder.now += 1
    try desk.library.saveShortcuts(["fill": .unbound])
    desk.sync.syncNow()

    #expect(desk.sync.state == .upToDate)
    #expect(desk.store.entries["shortcut/fill"] != nil)
  }

  @Test("a delete goes before what is new, as it makes room")
  func sendsDeletesFirst() throws {
    let scene = try fillCloudWithScene()

    try desk.library.deleteScene(scene)
    desk.folder.now += 1
    try desk.library.saveShortcuts(["fill": .unbound])
    desk.sync.syncNow()

    #expect(desk.sync.state == .upToDate)
    #expect(desk.store.entries["shortcut/fill"] != nil)
  }

  @Test("with every key taken a delete makes room only once its marker is old")
  func waitsForAKey() throws {
    let scene = try desk.library.addScene(named: "Work", windows: [])
    desk.sync.syncNow()
    cloud.deliver(among: desk.store)
    cloud.values.merge(fill(keys: 1023)) { $1 }
    cloud.deliver(among: desk.store)
    try desk.library.saveShortcuts(["fill": .unbound])

    try desk.library.deleteScene(scene)
    desk.sync.syncNow()
    #expect(desk.sync.state == .storageFull(unsent: 1, limit: .items))

    desk.wait(days: 91)
    desk.sync.syncNow()
    #expect(desk.sync.state == .upToDate)
    #expect(desk.store.entries["shortcut/fill"] != nil)
  }

  @Test("when both keys and bytes run out, it tells of the keys, as a delete does not free those")
  func tellsOfKeysBeforeBytes() throws {
    cloud.values = fill(keys: 1022)
    cloud.values["other/big"] = Data(count: 998_500)
    cloud.deliver(among: desk.store)
    try rules(0..<2)
    try desk.library.addScene(named: String(repeating: "n", count: 600), windows: [])

    desk.sync.syncNow()

    #expect(desk.sync.state == .storageFull(unsent: 2, limit: .items))
  }

  @Test("over the megabyte, as when two Macs filled it apart, a delete still gets there")
  func deletesWhenOverTheLimit() throws {
    let halves = "layout/5A0E0000-0000-4000-8000-000000000200"
    try desk.library.rename(Layout.halves.id, to: "Two up")
    desk.sync.syncNow()
    cloud.deliver(among: desk.store)
    cloud.values["other/1"] = Data(count: 1_000_000)
    cloud.deliver(among: desk.store)

    try desk.library.delete(Layout.halves.id)
    desk.sync.syncNow()
    cloud.deliver(among: desk.store)

    #expect(cloud.text(of: halves)?.contains(#""deleted":true"#) == true)
    #expect(desk.sync.state == .upToDate)
  }

  @Test("when iCloud itself refuses with every key taken, it is the keys that ran out")
  func tellsWhenICloudHasNoKeys() {
    cloud.values = fill(keys: 1024)
    cloud.deliver(among: desk.store)

    desk.store.onEvent?(.storageFull)

    #expect(desk.sync.state == .storageFull(unsent: 0, limit: .items))
  }

  @Test("when iCloud itself says it is full, that stays until something is gone from it")
  func believesICloud() throws {
    cloud.values = fill(keys: 3)
    cloud.deliver(among: desk.store)

    desk.store.onEvent?(.storageFull)
    #expect(desk.sync.state == .storageFull(unsent: 0, limit: .size))
    desk.sync.syncNow()
    #expect(desk.sync.state == .storageFull(unsent: 0, limit: .size))

    cloud.values["other/0"] = nil
    cloud.deliver(among: desk.store)
    #expect(desk.sync.state == .upToDate)
  }
}
