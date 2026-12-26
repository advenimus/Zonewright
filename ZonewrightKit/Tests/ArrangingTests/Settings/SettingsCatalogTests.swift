import Arranging
import DesktopKit
import Library
import Testing
import ZoneModel

@Suite("The rows of the settings")
@MainActor
struct SettingsCatalogTests {
  /// The rows of version 1.0.0 by the ids they had, with the title each had then.
  private static let earlier: [(id: String, title: String, page: WindowPage)] = [
    ("displayLayouts", "Layout for each display", .layouts),
    ("spaceLayouts", "Use a different layout in each Space", .layouts),
    ("layoutNames", "Show the layout's name when the Space changes", .layouts),
    ("tiling", "macOS also places windows you drag", .snapping),
    ("snapKey", "Show zones while holding", .snapping),
    ("spanKey", "Cover several zones by also holding", .snapping),
    ("opacity", "Zone highlight opacity", .snapping),
    ("ticks", "Trackpad tick", .snapping),
    ("edges", "Snap at edges and corners", .snapping),
    ("restoreSize", "Restore size when dragged away", .snapping),
    ("dividers", "Drag dividers to resize", .snapping),
    ("gap", "Gap between windows", .snapping),
    ("margin", "Margin at screen edges", .snapping),
    ("dragAnywhere", "Drag from anywhere", .snapping),
    ("greenButton", "Zones on the green button", .snapping),
    ("holdPreview", "Hold the snap key to see zones", .snapping),
    ("holdDelay", "Delay", .snapping),
    ("showsOnlySet", "Show only actions with a shortcut", .shortcuts),
    ("defaultKeys", "Default shortcuts use", .shortcuts),
    ("resetKeys", "Your changes", .shortcuts),
    ("saveScene", "Save Windows as a Scene…", .automation),
    ("switchProfiles", "Switch profiles when displays change", .automation),
    ("newProfile", "New From Current Setup…", .automation),
    ("newEmptyProfile", "New Empty Profile…", .automation),
    ("addAppRule", "Add App", .automation),
    ("linkActions", "Let links run actions", .automation),
    ("launchAtLogin", "Launch at login", .general),
    ("dockIcon", "Show in Dock", .general),
    ("appearance", "Appearance", .general),
    ("accent", "Accent color", .general),
    ("zoneNumbers", "Show zone numbers", .general),
    ("animation", "Animate snaps", .general),
    ("focusMode", "Focus Mode", .general),
    ("dimming", "Dimming", .general),
    ("sync", "Sync with iCloud", .general),
    ("sync layouts", "Layouts", .general),
    ("sync scenes", "Scenes", .general),
    ("sync appRules", "App rules", .general),
    ("sync shortcuts", "Shortcuts", .general),
    ("automaticUpdates", "Check for updates automatically", .about),
    ("version", "Version", .about),
    ("access", "Access", .general),
    ("diagnostics", "Diagnostics", .about),
    ("tour", "Tour", .about),
    ("projectPage", "Project page", .about),
    ("licenses", "Licenses", .about),
  ]

  private let bench: SpaceBench
  private let mail = AppID(rawValue: "com.example.mail")

  /// A Mac on which every row shows.
  init() async throws {
    bench = try SpaceBench()
    try await bench.start()
    bench.desktop.setTiling([.sideEdges])
    await bench.arranger.readTiling()
    bench.arranger.holdPreview.isOn = true
    _ = await bench.arranger.perform(.saveScene("Desk"))
    try bench.library.save(AppRule(app: mail, action: .ignore))
  }

  private func catalog(
    sync: SyncSettings? = SyncSettings(isOn: true), hasUpdates: Bool = true,
    hasProjectPage: Bool = true
  ) -> SettingsCatalog {
    SettingsCatalog(
      arranger: bench.arranger,
      shortcuts: [.shortcut("fillLayout", "Fill Layout", in: "All Windows")], sync: sync,
      hasUpdates: hasUpdates, hasProjectPage: hasProjectPage,
      appName: { [mail] in $0 == mail ? "Mail" : nil })
  }

  private func ids(_ catalog: SettingsCatalog) -> [String] {
    WindowPage.allCases.flatMap { catalog.rows(on: $0).map(\.id) }
  }

  @Test("no row of version 1.0.0 is lost, and its old title still finds it on its page")
  func keepsEveryRow() {
    let catalog = catalog()

    for row in Self.earlier {
      #expect(
        catalog.rows(on: row.page).contains { $0.id == row.id }, "\(row.id) is on \(row.page)")
      #expect(
        catalog.hits(for: row.title).contains { $0.row.id == row.id && $0.page == row.page },
        "\(row.title) finds \(row.id)")
    }
  }

  @Test("what the person made has a row too, each on its page")
  func listsWhatThePersonMade() throws {
    let catalog = catalog()
    let library = bench.library
    let scene = try #require(library.scenes.first)
    let profile = try #require(library.profiles.first)

    let layouts = catalog.rows(on: .layouts)
    for layout in library.layouts { #expect(layouts.contains(.layout(layout))) }
    for display in [bench.main, bench.left] { #expect(layouts.contains(.display(display))) }
    #expect(layouts.map(\.id).contains("space mail on main"))
    #expect(layouts.map(\.id).contains("space chat on left"))
    #expect(!layouts.map(\.id).contains("space film on main"))

    let automation = catalog.rows(on: .automation)
    #expect(automation.contains(.scene(scene)))
    #expect(automation.contains(.scene(of: profile)))
    #expect(automation.contains(.profile(profile)))
    #expect(automation.first { $0.id == "app rule com.example.mail" }?.title == "Mail")
    #expect(catalog.rows(on: .shortcuts).map(\.id).contains("fillLayout"))
  }

  @Test("every row has an id of its own")
  func hasNoRowTwice() {
    let ids = ids(catalog())
    #expect(Set(ids).count == ids.count)
  }

  @Test("rows that do not show now are left out")
  func leavesOutWhatDoesNotShow() {
    bench.arranger.holdPreview.isOn = false
    bench.arranger.snapSettings.snapsAtEdges = false
    bench.arranger.usesSpaceLayouts = false

    let hidden = [
      "holdDelay", "tiling", "space mail on main", "sync", "sync layouts", "automaticUpdates",
      "projectPage",
    ]
    let now = ids(catalog(sync: nil, hasUpdates: false, hasProjectPage: false))
    #expect(Set(now).isDisjoint(with: hidden))
    #expect(now.contains("spaceLayouts"))
    #expect(now.contains("layoutNames"))
    #expect(now.contains("version"))

    let withSyncOff = ids(catalog(sync: SyncSettings(isOn: false)))
    #expect(withSyncOff.contains("sync"))
    #expect(!withSyncOff.contains("sync layouts"))
  }

  @Test("a Space is named by its display only when there are several")
  func namesSpaces() async throws {
    let arranger = bench.arranger
    #expect(arranger.name(of: bench.code, on: bench.main) == "Space 2 on Display")

    bench.desktop.connect([bench.main])
    try await bench.waitUntil { arranger.displays.count == 1 }
    #expect(arranger.name(of: bench.code, on: bench.main) == "Space 2")
  }

  @Test("the sections that have something to say are known")
  func knowsTrouble() async throws {
    let arranger = bench.arranger
    #expect(arranger.sectionsWithTrouble(pausesShortcuts: true) == [.snapping, .shortcuts])

    arranger.snapSettings.snapsAtEdges = false
    #expect(arranger.sectionsWithTrouble(pausesShortcuts: false) == [])

    bench.desktop.setAccess(.none)
    try await bench.waitUntil { arranger.access == Access.none }
    #expect(arranger.sectionsWithTrouble(pausesShortcuts: false) == [.general])
  }
}
