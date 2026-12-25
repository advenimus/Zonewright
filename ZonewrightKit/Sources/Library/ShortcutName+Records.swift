import ZoneModel

extension ShortcutName {
  public static func restoreScene(_ scene: SceneID) -> String {
    "restoreScene-\(scene.rawValue.uuidString)"
  }

  public static func activateProfile(_ profile: ProfileID) -> String {
    "activateProfile-\(profile.rawValue)"
  }
}
