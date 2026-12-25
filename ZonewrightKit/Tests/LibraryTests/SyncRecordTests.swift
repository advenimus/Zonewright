import Foundation
import Library
import Testing
import ZoneModel

/// What happens to single records on their way: old ones, odd ones, and dates that are wrong.
@Suite("Records in iCloud")
@MainActor
struct SyncRecordTests {
  private let cloud = FakeICloud()
  private let desk = SyncedMac("desk")
  private let laptop = SyncedMac("laptop")
  private let halves = "layout/5A0E0000-0000-4000-8000-000000000200"

  private func exchange() {
    desk.sync.syncNow()
    laptop.sync.syncNow()
    cloud.deliver(among: desk.store, laptop.store)
  }

  private func put(_ text: String, for key: String) {
    cloud.values[key] = Data(text.utf8)
    cloud.deliver(among: desk.store, laptop.store)
  }

  @Test(
    "what a newer Zonewright wrote stays in iCloud as it is, and the rest syncs",
    arguments: [
      #"{"deleted":false,"device":"new","id":"5A0E0000-0000-4000-8000-000000000200","kind":"layout","modified":"2026-01-01T00:00:00.000Z","value":{"tiles":[]},"version":2}"#,
      #"{"deleted":true,"device":"new","id":"5A0E0000-0000-4000-8000-000000000200","kind":"layout","modified":"2026-01-01T00:00:00.000Z","version":2}"#,
      #"{"deleted":false,"device":"new","id":"5A0E0000-0000-4000-8000-000000000200","kind":"layout","modified":"2026-01-01T00:00:00.000Z","value":{"name":7},"version":1}"#,
      #"{"form":"another"}"#,
    ])
  func leavesNewerRecords(newer: String) throws {
    put(newer, for: halves)
    put(#"{"kind":"hologram","id":"1"}"#, for: "hologram/1")

    try desk.library.rename(Layout.halves.id, to: "Two up")
    try desk.library.rename(Layout.threeColumns.id, to: "Thirds")
    exchange()

    #expect(cloud.text(of: halves) == newer)
    #expect(cloud.text(of: "hologram/1") == #"{"kind":"hologram","id":"1"}"#)
    #expect(desk.library.layouts.map(\.name) == ["Thirds", "Two up", "Main and sidebar"])
    #expect(!desk.library.isReadOnly)
    #expect(laptop.library.layouts.map(\.name) == ["Thirds", "Halves", "Main and sidebar"])
    #expect(desk.sync.hasNewerItems)
    #expect(desk.sync.state == .upToDate)
  }

  @Test("a newer Zonewright takes what an older one wrote, and all that is written of it stays")
  func carriesUnknownFields() throws {
    let record =
      #"{"deleted":false,"device":"new","extra":[1],"id":"fill","kind":"shortcut","modified":"2026-01-01T00:00:00.000Z","value":{"hint":"x","unbound":true},"version":1}"#
    put(record, for: "shortcut/fill")
    #expect(desk.library.shortcuts == ["fill": .unbound])
    #expect(!desk.sync.hasNewerItems)

    let next = FakeICloud()
    desk.store.signIn(to: next)
    next.deliver(among: desk.store)

    #expect(next.text(of: "shortcut/fill") == record)
  }

  @Test("a record under the key of another is not taken")
  func ignoresAMisplacedRecord() {
    put(
      #"{"deleted":true,"device":"new","id":"5A0E0000-0000-4000-8000-000000000200","kind":"layout","modified":"2027-01-01T00:00:00.000Z","version":1}"#,
      for: "layout/other")

    #expect(desk.library.layouts == Layout.starting)
  }

  @Test("a delete marker is gone from iCloud and both Macs after 90 days, and is not put back")
  func expiresDeleteMarkers() throws {
    try desk.library.saveShortcuts(["fill": .unbound])
    exchange()
    try desk.library.saveShortcuts(["fill": nil])
    exchange()
    #expect(cloud.text(of: "shortcut/fill")?.contains(#""deleted":true"#) == true)

    for mac in [desk, laptop] { mac.wait(days: 89) }
    exchange()
    #expect(cloud.values["shortcut/fill"] != nil)

    for mac in [desk, laptop] { mac.wait(days: 2) }
    exchange()

    #expect(cloud.values["shortcut/fill"] == nil)
    #expect(laptop.library.shortcuts.isEmpty)

    // Each Mac still has the marker in its file, as nothing has been saved since.
    exchange()
    #expect(cloud.values["shortcut/fill"] == nil)
  }

  @Test("an old delete marker still deletes on a Mac that was away")
  func deletesAfterALongTime() throws {
    try desk.library.saveShortcuts(["fill": .unbound])
    exchange()
    laptop.store.access = .offline
    try desk.library.saveShortcuts(["fill": nil])
    desk.sync.syncNow()
    cloud.deliver(among: desk.store, laptop.store)

    laptop.wait(days: 100)
    laptop.store.access = .ready
    cloud.deliver(among: laptop.store)

    #expect(laptop.library.shortcuts.isEmpty)
  }

  @Test("two Macs that disagree on the time do not send a delete marker back and forth")
  func settlesWithClocksApart() throws {
    laptop.wait(days: 400)
    try desk.library.delete(Layout.halves.id)

    exchange()
    exchange()

    #expect(laptop.library.layouts == [Layout.threeColumns, Layout.mainAndSidebar])
  }

  @Test("a change made after another arrived wins, though that Mac's clock is years ahead")
  func winsOverAClockAhead() throws {
    laptop.wait(days: 1000)
    try laptop.library.rename(Layout.halves.id, to: "From the future")
    exchange()

    try desk.library.rename(Layout.halves.id, to: "Two up")
    exchange()

    #expect(laptop.library.layouts[1].name == "Two up")
  }

  @Test("with each layout deleted on another Mac, both have the same way out and do not double it")
  func survivesLosingEveryLayout() throws {
    try desk.library.delete(Layout.halves.id)
    try desk.library.delete(Layout.threeColumns.id)
    try laptop.library.delete(Layout.mainAndSidebar.id)

    exchange()
    exchange()

    for mac in [desk, laptop] {
      #expect(mac.library.layouts.map(\.name) == ["Three columns"])
    }

    try desk.library.rename(desk.library.layouts[0].id, to: "Edited")
    exchange()
    for mac in [desk, laptop] { #expect(mac.library.layouts.map(\.name) == ["Edited"]) }
    try laptop.library.rename(laptop.library.layouts[0].id, to: "Usable")
    exchange()
    for mac in [desk, laptop] { #expect(mac.library.layouts.map(\.name) == ["Usable"]) }
  }

  @Test("an app with a very long identifier syncs too")
  func syncsLongIdentifiers() throws {
    let long = AppRule(
      app: AppID(rawValue: "org." + String(repeating: "é", count: 200)), action: .ignore)
    let edge = AppRule(app: AppID(rawValue: String(repeating: "a", count: 120)), action: .ignore)
    try desk.library.save(long)
    try desk.library.save(edge)

    exchange()

    #expect(laptop.library.ignoredApps == [long.app, edge.app])
    #expect(cloud.values.keys.contains("appRule/" + edge.app.rawValue))
  }

  @Test("a delete also takes away what the file has twice")
  func deletesRepeatedRecords() throws {
    let scene =
      #"{"id":"66666666-6666-6666-6666-666666666666","kind":"savedScene","version":1,"#
      + #""modified":"2026-01-01T00:00:00.000Z","device":"d","deleted":"#
    let twice = scene + #"false,"value":{"name":"Work","opensMissingApps":false,"windows":[]}}"#
    try desk.folder.write(
      "{\"schema\":1,\"records\":[\(twice),\(twice)]}", to: "library.json")

    put(
      scene.replacingOccurrences(of: "2026-01", with: "2026-12") + "true}",
      for: "savedScene/66666666-6666-6666-6666-666666666666")

    #expect(desk.library.scenes.isEmpty)
  }
}
