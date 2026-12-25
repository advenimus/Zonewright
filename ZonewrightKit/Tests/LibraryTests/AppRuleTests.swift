import Foundation
import Library
import Testing
import ZoneModel

@Suite("App rules")
@MainActor
struct AppRuleTests {
  private let folder = LibraryFolder()
  private let editor = AppID(rawValue: "com.example.editor")
  private let mail = AppID(rawValue: "com.example.mail")
  private let desk = DisplayID(rawValue: "desk")
  private let zone = Layout.halves.zones[1].id

  @Test("are kept in the file that can sync, one for each app, in the order made")
  func savesRules() throws {
    let library = folder.open()

    try library.save(AppRule(app: mail, action: .ignore))
    try library.save(AppRule(app: editor, action: .ignore))
    try library.save(AppRule(app: mail, action: .place(zone, desk)))

    let again = folder.open()
    #expect(
      again.appRules == [
        AppRule(app: mail, action: .place(zone, desk)), AppRule(app: editor, action: .ignore),
      ])
    #expect(again.rule(for: mail)?.action == .place(zone, desk))
    #expect(try folder.text(of: "library.json").contains("com.example.mail"))
  }

  @Test("tell which apps to leave alone")
  func tellsIgnoredApps() throws {
    let library = folder.open()
    try library.save(AppRule(app: editor, action: .ignore))
    try library.save(AppRule(app: mail, action: .place(zone, desk)))

    #expect(library.ignores(editor))
    #expect(!library.ignores(mail))
    #expect(!library.ignores(AppID(rawValue: "com.example.other")))
    #expect(!library.ignores(nil))
  }

  @Test("can be deleted, and made again")
  func deletesRules() throws {
    let library = folder.open()
    try library.save(AppRule(app: editor, action: .ignore))

    try library.deleteRule(for: editor)

    #expect(folder.open().appRules.isEmpty)
    try library.save(AppRule(app: editor, action: .place(zone, desk)))
    #expect(folder.open().appRules == [AppRule(app: editor, action: .place(zone, desk))])
  }

  @Test("whose zone is deleted stay, and say that it is gone")
  func keepsRulesWithoutTheirZone() throws {
    let library = folder.open()
    let rule = AppRule(app: editor, action: .place(zone, desk))
    try library.save(rule)
    #expect(library.zone(zone) == Layout.halves.zones[1])
    #expect(library.layout(with: zone)?.id == Layout.halves.id)
    #expect(!library.hasLostZone(rule))

    try library.delete(Layout.halves.id)

    #expect(library.appRules == [rule])
    #expect(library.hasLostZone(rule))
    #expect(!library.hasLostZone(AppRule(app: mail, action: .ignore)))
    #expect(library.rules(placingIn: Layout.halves).map(\.app) == [editor])
    #expect(library.rules(placingIn: .threeColumns).isEmpty)
  }

  @Test("are not made for a zone that is not there")
  func refusesAMissingZone() throws {
    let library = folder.open()

    #expect(throws: LibraryError.noSuchZone) {
      try library.save(AppRule(app: editor, action: .place(ZoneID(), desk)))
    }
    #expect(library.appRules.isEmpty)
  }

  @Test("are told of, as is a change of what a layout does with new windows")
  func reportsChanges() throws {
    let library = folder.open()
    var changes = 0
    library.onChange { changes += 1 }

    try library.save(AppRule(app: editor, action: .ignore))
    #expect(changes == 1)
    try library.setFillsEmptyZones(true, for: Layout.halves.id)
    #expect(changes == 2)
  }

  @Test("a rule of a kind this build does not know is left as it was")
  func keepsUnknownRules() throws {
    try folder.write(
      """
      {"schema":1,"records":[{"id":"com.example.mail","kind":"appRule","version":1,\
      "modified":"2026-12-01T00:00:00.000Z","device":"other","deleted":false,\
      "value":{"action":"dance"}}]}
      """, to: "library.json")

    let library = folder.open()
    try library.save(AppRule(app: editor, action: .ignore))

    #expect(library.appRules.map(\.app) == [editor])
    #expect(try folder.text(of: "library.json").contains("dance"))
  }
}

@Suite("Layouts that fill empty zones")
@MainActor
struct AutoFillTests {
  private let folder = LibraryFolder()

  @Test("fill none until told to, and the choice is kept in the file that can sync")
  func savesTheChoice() throws {
    let library = folder.open()
    #expect(!library.fillsEmptyZones(Layout.halves.id))

    try library.setFillsEmptyZones(true, for: Layout.halves.id)

    #expect(folder.open().fillsEmptyZones(Layout.halves.id))
    #expect(!folder.open().fillsEmptyZones(Layout.threeColumns.id))
    #expect(try folder.text(of: "library.json").contains("autoFill"))

    try library.setFillsEmptyZones(false, for: Layout.halves.id)
    #expect(!folder.open().fillsEmptyZones(Layout.halves.id))
  }

  @Test("pass the choice on to a copy, and it goes with the layout")
  func followsTheLayout() throws {
    let library = folder.open()
    try library.setFillsEmptyZones(true, for: Layout.halves.id)

    let copy = try library.duplicate(Layout.halves.id)
    try library.delete(Layout.halves.id)

    #expect(library.fillsEmptyZones(copy))
    #expect(!library.fillsEmptyZones(Layout.halves.id))
    #expect(throws: LibraryError.noSuchLayout) {
      try library.setFillsEmptyZones(true, for: Layout.halves.id)
    }
  }
}
