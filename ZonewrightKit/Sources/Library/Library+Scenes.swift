import Foundation
import ZoneModel

extension Library {
  public func scene(_ id: SceneID) -> SavedScene? {
    scenes.first { $0.id == id }
  }

  @discardableResult
  public func addScene(
    named name: String, windows: [SceneWindow]
  ) throws(LibraryError) -> SceneID {
    let name = name.asName
    guard !name.isEmpty else { throw .emptyName }
    let scene = SavedScene(
      id: SceneID(), name: name, opensMissingApps: false, windows: windows)
    try changeLayouts { saved, stamp throws(LibraryError) in try saved.put(scene, stamp) }
    return scene.id
  }

  public func updateScene(_ id: SceneID, windows: [SceneWindow]) throws(LibraryError) {
    try changeScene(id) { scene throws(LibraryError) in
      SavedScene(
        id: id, name: scene.name, opensMissingApps: scene.opensMissingApps, windows: windows)
    }
  }

  public func renameScene(_ id: SceneID, to name: String) throws(LibraryError) {
    let name = name.asName
    try changeScene(id) { scene throws(LibraryError) in
      guard !name.isEmpty else { throw .emptyName }
      return SavedScene(
        id: id, name: name, opensMissingApps: scene.opensMissingApps, windows: scene.windows)
    }
  }

  public func setOpensMissingApps(_ opens: Bool, for id: SceneID) throws(LibraryError) {
    try changeScene(id) { scene throws(LibraryError) in
      SavedScene(id: id, name: scene.name, opensMissingApps: opens, windows: scene.windows)
    }
  }

  public func deleteScene(_ id: SceneID) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      _ = try saved.scene(id)
      saved.putDeleteMarker(for: id, stamp)
    }
  }

  /// The scene to restore when a profile becomes active, or nil when it has none that is left.
  public func scene(for profile: ProfileID) -> SceneID? {
    let saved = profileScenes[profile.rawValue].flatMap(UUID.init(uuidString:))
    return saved.map(SceneID.init(rawValue:)).flatMap { scene($0)?.id }
  }

  public func setScene(_ scene: SceneID?, for profile: ProfileID) throws(LibraryError) {
    try changeDisplayChoice { saved, stamp, records throws(LibraryError) in
      if let scene { _ = try records.scene(scene) }
      _ = try saved.value(of: profile)
      try saved.put(scene: scene, for: profile, stamp)
    }
  }

  private func changeScene(
    _ id: SceneID, _ change: (SavedScene) throws(LibraryError) -> SavedScene
  ) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      try saved.put(change(try saved.scene(id)), stamp)
    }
  }
}
