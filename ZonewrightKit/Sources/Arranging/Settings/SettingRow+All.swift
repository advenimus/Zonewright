import DesktopKit
import Library
import ZoneModel

/// Every row the search can find. A view takes its title from here, so that what is searched for and
/// what is shown are the same words. An id never changes, as the app's views and links go by it.
extension SettingRow {
  // MARK: Layouts

  public static let displayLayouts = SettingRow(
    "displayLayouts", "Layout for each display", keywords: ["monitor", "screen"])
  public static let spaceLayouts = SettingRow(
    "spaceLayouts", "Use a different layout in each Space",
    keywords: ["desktop", "Mission Control"])
  public static let layoutNames = SettingRow(
    "layoutNames", "Show the layout's name when it changes", keywords: ["Space"])

  public static func layout(_ layout: Layout) -> SettingRow {
    SettingRow(
      "layout \(layout.id.rawValue)", layout.name,
      keywords: ["edit", "rename", "duplicate", "delete"])
  }

  public static func display(_ display: Display) -> SettingRow {
    SettingRow(
      "display \(display.id.rawValue)", display.name, keywords: ["layout", "monitor", "screen"])
  }

  @MainActor
  public static func space(
    _ space: SpaceID, on display: Display, in arranger: Arranger
  ) -> SettingRow {
    SettingRow(
      "space \(space.rawValue) on \(display.id.rawValue)",
      arranger.name(of: space, on: display), keywords: ["layout"])
  }

  // MARK: Snapping

  public static let tiling = SettingRow(
    "tiling", "macOS also places windows you drag", keywords: ["macOS window tiling", "turn off"])
  public static let opacity = SettingRow(
    "opacity", "Highlight strength",
    keywords: ["zone highlight opacity", "transparency", "see through"])
  public static let gap = SettingRow("gap", "Gap between windows", keywords: ["spacing", "room"])
  public static let margin = SettingRow(
    "margin", "Margin at screen edges", keywords: ["spacing", "room"])
  public static let snapKey = SettingRow(
    "snapKey", "Show zones while holding", keywords: ["snap key"])
  public static let spanKey = SettingRow(
    "spanKey", "Cover several zones by also holding", keywords: ["span key"])
  public static let edges = SettingRow(
    "edges", "Edges and corners", keywords: ["snap at edges and corners", "halves", "quarters"])
  public static let greenButton = SettingRow(
    "greenButton", "Green button", keywords: ["zones on the green button", "picker"])
  public static let dragAnywhere = SettingRow(
    "dragAnywhere", "Drag from anywhere", keywords: ["move"])
  public static let restoreSize = SettingRow(
    "restoreSize", "Restore size when dragged away", keywords: ["unsnap"], isInMoreOptions: true)
  public static let dividers = SettingRow(
    "dividers", "Drag dividers to resize", keywords: ["line", "handle"], isInMoreOptions: true)
  public static let ticks = SettingRow(
    "ticks", "Trackpad tick", keywords: ["haptics", "feel"], isInMoreOptions: true)
  public static let holdPreview = SettingRow(
    "holdPreview", "Hold the snap key to see zones", keywords: ["preview"], isInMoreOptions: true)
  public static let holdDelay = SettingRow(
    "holdDelay", "Delay", keywords: ["preview", "hold the snap key"], isInMoreOptions: true)

  // MARK: Shortcuts

  public static let showsOnlySet = SettingRow(
    "showsOnlySet", "Show only actions with a shortcut", keywords: ["filter"])
  public static let defaultKeys = SettingRow(
    "defaultKeys", "Default shortcuts use",
    keywords: ["VoiceOver", "Control Option", "Control Command"], isInMoreOptions: true)
  public static let resetKeys = SettingRow(
    "resetKeys", "Your changes", keywords: ["reset all shortcuts"], isInMoreOptions: true)

  /// `id` is the name the shortcut is saved under.
  public static func shortcut(_ id: String, _ title: String, in group: String) -> SettingRow {
    SettingRow(id, title, keywords: [group, "shortcut"])
  }

  // MARK: Automation

  public static let saveScene = SettingRow(
    "saveScene", "Save windows as a scene…", keywords: ["new scene"])
  public static let switchProfiles = SettingRow(
    "switchProfiles", "Switch profiles when displays change",
    keywords: ["display profiles", "automatic"])
  public static let newProfile = SettingRow(
    "newProfile", "New display profile…",
    keywords: ["add display profile", "new from current setup…"])
  public static let newEmptyProfile = SettingRow(
    "newEmptyProfile", "New empty profile…", keywords: ["add display profile"])
  public static let addAppRule = SettingRow(
    "addAppRule", "Add app", keywords: ["app rule", "ignore", "new rule"])
  public static let linkActions = SettingRow(
    "linkActions", "Let links run actions", keywords: ["automation", "zonewright://"],
    isInMoreOptions: true)

  public static func scene(_ scene: SavedScene) -> SettingRow {
    SettingRow(
      "scene \(scene.id.rawValue)", scene.name,
      keywords: ["scene", "restore", "rename", "delete", "open missing apps"])
  }

  /// The scene that a display profile brings.
  public static func scene(of profile: DisplayProfile) -> SettingRow {
    SettingRow(
      "scene of \(profile.id)", profile.name, keywords: ["scene of display profile"])
  }

  public static func profile(_ profile: DisplayProfile) -> SettingRow {
    SettingRow(
      "profile \(profile.id)", profile.name,
      keywords: ["display profile", "use", "rename", "delete"])
  }

  /// `name` is what the person calls the app, or nil when it is not on this Mac.
  public static func appRule(_ rule: AppRule, name: String?) -> SettingRow {
    SettingRow(
      "app rule \(rule.app.rawValue)", name ?? rule.app.rawValue,
      keywords: ["app rule", "ignore", "open in a zone", "delete"])
  }

  // MARK: General

  public static let appearance = SettingRow(
    "appearance", "Appearance", keywords: ["light", "dark", "theme"])
  public static let accent = SettingRow("accent", "Accent color", keywords: ["colour", "theme"])
  public static let zoneNumbers = SettingRow("zoneNumbers", "Show zone numbers")
  public static let animation = SettingRow(
    "animation", "Animate snaps", keywords: ["motion", "glide"])
  public static let focusMode = SettingRow("focusMode", "Focus Mode", keywords: ["dim"])
  public static let dimming = SettingRow("dimming", "Dimming", keywords: ["Focus Mode"])
  public static let launchAtLogin = SettingRow(
    "launchAtLogin", "Open at login", keywords: ["launch at login", "startup", "start"])
  public static let sync = SettingRow(
    "sync", "Sync with iCloud", keywords: ["Macs", "Sync Now", "status"])
  public static let access = SettingRow(
    "access", "Access", keywords: ["accessibility", "permission", "privacy"])
  public static let dockIcon = SettingRow(
    "dockIcon", "Show in Dock", keywords: ["icon"], isInMoreOptions: true)

  public static func synced(_ kind: SyncedKind) -> SettingRow {
    let title =
      switch kind {
      case .layouts: "Sync layouts"
      case .scenes: "Sync scenes"
      case .appRules: "Sync app rules"
      case .shortcuts: "Sync shortcuts"
      }
    return SettingRow(
      "sync \(kind.rawValue)", title, keywords: ["iCloud"], isInMoreOptions: true)
  }

  // MARK: About

  public static let version = SettingRow(
    "version", "Version", keywords: ["about", "check for updates", "release"])
  public static let automaticUpdates = SettingRow(
    "automaticUpdates", "Check for updates automatically", keywords: ["new version", "release"])
  public static let tour = SettingRow("tour", "Tour", keywords: ["learn", "welcome", "help"])
  public static let projectPage = SettingRow(
    "projectPage", "Project page", keywords: ["source", "website", "help"])
  public static let diagnostics = SettingRow(
    "diagnostics", "Diagnostics", keywords: ["export", "log", "problem", "bug", "support", "help"])
  public static let licenses = SettingRow(
    "licenses", "Licenses", keywords: ["GPL", "open source", "credits", "copyright"])
}
