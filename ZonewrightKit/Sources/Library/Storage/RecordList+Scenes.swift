import Foundation
import ZoneModel

struct SceneValue: Codable {
  struct WindowValue: Codable {
    /// Bundle identifier.
    let app: String
    let display: String
    /// The display's usable area, in screen points.
    let areaLeft: Double
    let areaTop: Double
    let areaWide: Double
    let areaHigh: Double
    /// Relative to the usable area.
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    /// In screen points.
    let left: Double
    let top: Double
    let pointsWide: Double
    let pointsHigh: Double
    /// In points. Missing for a window that was in no zone.
    let gap: Double?
    let margin: Double?
  }

  let name: String
  let opensMissingApps: Bool
  let windows: [WindowValue]

  init(_ scene: SavedScene) {
    name = scene.name
    opensMissingApps = scene.opensMissingApps
    windows = scene.windows.map { window in
      WindowValue(
        app: window.app.rawValue, display: window.display.rawValue,
        areaLeft: window.usableArea.x, areaTop: window.usableArea.y,
        areaWide: window.usableArea.width, areaHigh: window.usableArea.height,
        x: window.relative.x, y: window.relative.y, width: window.relative.width,
        height: window.relative.height,
        left: window.absolute.x, top: window.absolute.y, pointsWide: window.absolute.width,
        pointsHigh: window.absolute.height,
        gap: window.spacing?.gap, margin: window.spacing?.margin)
    }
  }

  func scene(id: SceneID) throws -> SavedScene {
    let windows = try windows.map { window in
      let isInZone = window.gap != nil || window.margin != nil
      return SceneWindow(
        app: AppID(rawValue: window.app), display: DisplayID(rawValue: window.display),
        usableArea: try ScreenRect(
          x: window.areaLeft, y: window.areaTop, width: window.areaWide, height: window.areaHigh),
        relative: try FractionalRect(
          x: window.x, y: window.y, width: window.width, height: window.height),
        absolute: try ScreenRect(
          x: window.left, y: window.top, width: window.pointsWide, height: window.pointsHigh),
        spacing: isInZone ? Spacing(gap: window.gap ?? 0, margin: window.margin ?? 0) : nil)
    }
    return SavedScene(id: id, name: name, opensMissingApps: opensMissingApps, windows: windows)
  }
}

struct ProfileSceneValue: Codable {
  let scene: String
}

/// The scenes, and which one each display profile restores.
extension RecordList {
  /// In the order they were made.
  var scenes: [SavedScene] {
    values(of: .savedScene) { id, value in
      UUID(uuidString: id).flatMap { id in
        try? value.decoded(as: SceneValue.self).scene(id: SceneID(rawValue: id))
      }
    }.map(\.value)
  }

  func scene(_ id: SceneID) throws(LibraryError) -> SavedScene {
    guard let scene = scenes.first(where: { $0.id == id }) else { throw .noSuchScene }
    return scene
  }

  mutating func put(_ scene: SavedScene, _ stamp: Stamp) throws(LibraryError) {
    try put(SceneValue(scene), as: .savedScene, id: scene.id.rawValue.uuidString, stamp)
  }

  mutating func putDeleteMarker(for id: SceneID, _ stamp: Stamp) {
    putDeleteMarker(as: .savedScene, id: id.rawValue.uuidString, stamp)
  }

  /// Scene ids by profile id.
  var profileScenes: [String: String] {
    let saved = values(of: .profileScene) { _, value in
      try? value.decoded(as: ProfileSceneValue.self).scene
    }
    return Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0.value) })
  }

  mutating func put(
    scene: SceneID?, for profile: ProfileID, _ stamp: Stamp
  ) throws(LibraryError) {
    if let scene {
      let value = ProfileSceneValue(scene: scene.rawValue.uuidString)
      try put(value, as: .profileScene, id: profile.rawValue, stamp)
    } else {
      putDeleteMarker(as: .profileScene, id: profile.rawValue, stamp)
    }
  }
}
