import Foundation
import Library
import Testing
import ZoneModel

@Suite("Scenes")
@MainActor
struct SavedSceneTests {
  private let folder = LibraryFolder()

  private func window(
    _ app: String, x: Double = 0, spacing: Spacing? = nil
  ) throws -> SceneWindow {
    SceneWindow(
      app: AppID(rawValue: app), display: DisplayID(rawValue: "desk"),
      usableArea: try ScreenRect(x: 0, y: 25, width: 1440, height: 875),
      relative: try FractionalRect(x: 0, y: 0, width: 0.5, height: 1),
      absolute: try ScreenRect(x: x, y: 0, width: 600, height: 800), spacing: spacing)
  }

  @Test("are kept in the file that can sync, in the order made, with their windows in order")
  func addsScenes() throws {
    let library = folder.open()
    let windows = [
      try window("com.example.editor"),
      try window("com.example.editor", x: 600, spacing: Spacing(gap: 8, margin: 12)),
    ]

    let work = try library.addScene(named: " Work ", windows: windows)
    try library.addScene(named: "Play", windows: [try window("com.example.game")])

    let again = folder.open()
    #expect(again.scenes.map(\.name) == ["Work", "Play"])
    #expect(again.scenes[0].id == work)
    #expect(again.scenes[0].windows == windows)
    #expect(!again.scenes[0].opensMissingApps)
    #expect(try folder.text(of: "library.json").contains("com.example.editor"))
    #expect(throws: LibraryError.emptyName) { try library.addScene(named: " ", windows: windows) }
  }

  @Test("can be renamed, updated, set to open apps, and deleted")
  func changesScenes() throws {
    let library = folder.open()
    let id = try library.addScene(named: "Work", windows: [try window("com.example.editor")])

    try library.renameScene(id, to: "Desk")
    try library.setOpensMissingApps(true, for: id)
    try library.updateScene(id, windows: [try window("com.example.mail")])

    let scene = try #require(folder.open().scene(id))
    #expect(scene.name == "Desk")
    #expect(scene.opensMissingApps)
    #expect(scene.windows == [try window("com.example.mail")])
    #expect(throws: LibraryError.emptyName) { try library.renameScene(id, to: "") }

    try library.deleteScene(id)

    #expect(folder.open().scenes.isEmpty)
    #expect(throws: LibraryError.noSuchScene) { try library.renameScene(id, to: "Desk") }
    #expect(throws: LibraryError.noSuchScene) {
      try library.updateScene(id, windows: [try window("com.example.mail")])
    }
  }

  @Test("chosen for a display profile stay on this Mac, and go with the scene or the profile")
  func choosesScenesForProfiles() throws {
    let library = folder.open()
    let scene = try library.addScene(named: "Work", windows: [try window("com.example.editor")])
    let profile = try library.addProfile(
      named: "Desk", for: [DisplayID(rawValue: "desk")], copyingLayoutsInUse: false)
    let synced = try folder.text(of: "library.json")

    try library.setScene(scene, for: profile)

    #expect(folder.open().scene(for: profile) == scene)
    #expect(folder.open().scene(for: .default) == nil)
    #expect(try folder.text(of: "library.json") == synced)

    try library.setScene(nil, for: profile)
    #expect(folder.open().scene(for: profile) == nil)

    try library.setScene(scene, for: profile)
    try library.deleteProfile(profile)
    #expect(library.scene(for: profile) == nil)

    try library.setScene(scene, for: .default)
    try library.deleteScene(scene)
    #expect(library.scene(for: .default) == nil)
    #expect(throws: LibraryError.noSuchScene) { try library.setScene(scene, for: .default) }
  }
}
