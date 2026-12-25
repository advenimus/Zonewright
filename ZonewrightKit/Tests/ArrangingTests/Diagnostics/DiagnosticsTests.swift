import Arranging
import DesktopKit
import DesktopSimulation
import Foundation
import Library
import TestSupport
import Testing
import ZoneModel

@Suite("Diagnostics")
@MainActor
struct DiagnosticsTests {
  private let display: Display
  private let desktop: SimulatedDesktop
  private let library: Library
  private let arranger: Arranger
  private let preferences: Preferences

  init() throws {
    display = Display(
      id: DisplayID(rawValue: "37D8832A-2D66-02CA-B9F7-8F30A301B230"),
      name: "Sam's Studio Display",
      bounds: try ScreenRect(x: 0, y: 0, width: 1200, height: 800),
      usableArea: try ScreenRect(x: 0, y: 25, width: 1200, height: 775), currentSpace: nil)
    desktop = SimulatedDesktop(
      access: .allApps, displays: [display],
      windows: [
        SimulatedWindow(
          id: WindowID(rawValue: 1), app: AppID(rawValue: "com.secret.bank"),
          frame: try ScreenRect(x: 100, y: 100, width: 600, height: 500))
      ],
      focusedWindow: WindowID(rawValue: 1))
    let halves = Layout.halves.renamed("Payroll Work")
    library = makeLibrary([halves, Layout.threeColumns.renamed("Divorce Papers")])
    arranger = Arranger(desktop: desktop, library: library)
    preferences = Preferences(defaults: MemoryDefaults())
  }

  private func report(
    log: [String] = [], covers: DiagnosticsFacts.LogSpan = .lastDay, hidden: [String] = []
  ) async -> DiagnosticsReport {
    await arranger.diagnostics(
      DiagnosticsFacts(
        appVersion: "1.2 (7)", systemVersion: "Version 26.1", isVoiceOverOn: false,
        launchesAtLogin: true, logLines: log, logSpan: covers, hiddenWords: hidden),
      preferences: preferences)
  }

  private func text(_ name: String, in report: DiagnosticsReport) throws -> String {
    try #require(report.files.first { $0.name == name }).text
  }

  private func everything(_ report: DiagnosticsReport) -> String {
    report.files.map(\.text).joined(separator: "\n")
  }

  @Test("says the versions and what access it has")
  func saysVersionsAndAccess() async throws {
    let about = try text("about.txt", in: await report())

    #expect(about.contains("Zonewright: 1.2 (7)"))
    #expect(about.contains("macOS: Version 26.1"))
    #expect(about.contains("Access: all apps"))
    #expect(about.contains("VoiceOver: off"))
  }

  @Test("holds no app, window, layout, scene or display name, and no display identifier")
  func holdsNoNames() async throws {
    #expect(await arranger.perform(.saveScene("Tax Evening")) == .done)
    let diary = AppID(rawValue: "com.private.diary")
    try library.save(AppRule(app: diary, action: .ignore))
    try library.save(
      AppRule(
        app: AppID(rawValue: "com.private.dating"),
        action: .place(Layout.threeColumns.zones[0].id, display.id)))
    // As an error from macOS could say it, for the app of a scene and that of a rule.
    let log = ["Could not open com.secret.bank.", "No answer from com.private.diary."]

    let all = everything(await report(log: log))

    for secret in [
      "com.secret", "bank", "com.private", "diary", "dating", "Payroll", "Divorce", "Tax Evening",
      "Studio Display", "Sam", "37D8832A",
    ] {
      #expect(!all.contains(secret), "\(secret) is in the report")
    }
    #expect(all.contains("Scenes: 1"))
  }

  @Test("gives each app rule by number, with the layout, zone and display it is for")
  func givesAppRules() async throws {
    let gone = Layout.halves.copied(named: "Gone")
    try library.add(gone)
    let rules: [AppRule.Action] = [
      .ignore, .place(Layout.threeColumns.zones[1].id, display.id),
      .place(gone.zones[0].id, DisplayID(rawValue: "projector")),
    ]
    for (number, action) in rules.enumerated() {
      try library.save(AppRule(app: AppID(rawValue: "com.example.\(number)"), action: action))
    }
    try library.delete(gone.id)

    #expect(
      try text("rules.txt", in: await report()) == """
        App rules: 3
        Rule 1: ignore
        Rule 2: open in zone 2 of layout 2, display 1
        Rule 3: open in a zone that is not there, a display that is not there

        """)
  }

  @Test("says which layouts fill empty zones, whether links run actions, and what syncs")
  func givesAutomaticThings() async throws {
    try library.setFillsEmptyZones(true, for: Layout.threeColumns.id)
    preferences.runsLinkActions = true
    preferences.sync = SyncSettings(isOn: true, kinds: [.layouts, .appRules])

    let report = await report()

    let layouts = try text("layouts.txt", in: report)
    #expect(layouts.contains("Layout 1\n"))
    #expect(layouts.contains("Layout 2, fills empty zones\n"))
    let settings = try text("settings.txt", in: report)
    #expect(settings.contains("Let links run actions: on\n"))
    #expect(settings.contains("Sync with iCloud: on, layouts, appRules\n"))
  }

  @Test("gives each layout's shapes under its number")
  func givesShapes() async throws {
    let layouts = try text("layouts.txt", in: await report())

    #expect(
      layouts.hasPrefix(
        """
        Layout 1
          Zone 1: left 0%, top 0%, width 50%, height 100%
          Zone 2: left 50%, top 0%, width 50%, height 100%

        Layout 2
          Zone 1: left 0%, top 0%, width 33.3%, height 100%
        """))
  }

  @Test("gives each display's size and the layout it uses, by number")
  func givesDisplays() async throws {
    try library.assign(Layout.threeColumns.id, to: display.id)

    let displays = try text("displays.txt", in: await report())

    #expect(
      displays == """
        Display 1
          Size: 1200 x 800 at 0, 0
          Usable area: 1200 x 775 at 0, 25
          Spaces: not read
          Layout: 2

        """)
  }

  @Test("gives the settings as they are now")
  func givesSettings() async throws {
    var snapping = preferences.snapSettings
    snapping.spacing = Spacing(gap: 8, margin: 4)
    preferences.snapSettings = snapping

    let settings = try text("settings.txt", in: await report())

    #expect(settings.contains("Snap key: shift\n"))
    #expect(settings.contains("Gap: 8\n"))
    #expect(settings.contains("Drag dividers to resize: on\n"))
    #expect(settings.contains("Margin: 4\n"))
    #expect(settings.contains("Launch at login: on\n"))
  }

  @Test("names a changed shortcut by the number of its layout or display")
  func givesShortcuts() async throws {
    try library.saveShortcuts([
      ShortcutName.switchLayout(Layout.threeColumns.id): .keys(
        KeyCombo(keyCode: 19, modifiers: [.control, .command])),
      ShortcutName.moveToZone(2, on: display.id): .unbound,
    ])

    let shortcuts = try text("shortcuts.txt", in: await report())

    #expect(shortcuts.contains("switchLayout, layout 2: control command, key code 19\n"))
    #expect(shortcuts.contains("moveToZone2, display 1: none\n"))
  }

  @Test("keeps the user name, home folder and identifiers out of the log")
  func cleansTheLog() async throws {
    let log = [
      "Saved to /Users/samdoe/Library/Zonewright for Sam Doe",
      "Not registered: switchLayout-2F1C9A52-6B0E-4C0B-9D1F-0E6E2B7A1C33",
      "Folder /Volumes/Sam Drive/homes/x and SAMDOE again",
    ]

    let text = try text("log.txt", in: await report(log: log, hidden: ["samdoe", "Sam Doe"]))

    #expect(
      text == """
        Zonewright's own lines from the last 24 hours.

        Saved to /Users/<user>/Library/Zonewright for <removed>
        Not registered: switchLayout-<id>
        Folder /Volumes/<disk>/homes/x and <removed> again

        """)
  }

  @Test("hides all of a word that has another hidden one in it")
  func hidesTheLongestFirst() async throws {
    let log = try text(
      "log.txt", in: await report(log: ["For Sam Doe"], hidden: ["Sam", "Sam Doe"]))

    #expect(log.hasSuffix("For <removed>\n"))
  }

  @Test("says when only the lines since the last start could be read")
  func saysWhatTheLogCovers() async throws {
    let log = try text("log.txt", in: await report(covers: .sinceStart))

    #expect(log.hasPrefix("Zonewright's own lines since it last started."))
  }

  @Test("saves every file in one zip, over one that is already there")
  func savesAZip() async throws {
    let folder = newLibraryFolder()
    let unpacked = folder.appending(path: "unpacked")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let zip = folder.appending(path: "report.zip")
    try Data("old".utf8).write(to: zip)
    let report = await report(log: ["a line"])

    try report.writeZip(to: zip)

    let ditto = Process()
    ditto.executableURL = URL(filePath: "/usr/bin/ditto")
    ditto.arguments = ["-x", "-k", zip.path, unpacked.path]
    try ditto.run()
    ditto.waitUntilExit()
    let inside = unpacked.appending(path: DiagnosticsReport.folderName)
    for file in report.files {
      let saved = try String(contentsOf: inside.appending(path: file.name), encoding: .utf8)
      #expect(saved == file.text)
    }
    #expect(
      try FileManager.default.contentsOfDirectory(atPath: inside.path).sorted()
        == report.files.map(\.name).sorted())
  }
}
