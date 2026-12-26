import DesktopKit
import Library
import ZoneModel

/// Which rows each page of the window has now, for the search. Rows that a page leaves out for now are
/// left out here too.
@MainActor
public struct SettingsCatalog {
  let arranger: Arranger
  let shortcuts: [SettingRow]
  let sync: SyncSettings?
  let hasUpdates: Bool
  let hasProjectPage: Bool
  let appName: (AppID) -> String?

  /// `shortcuts` has a row for each action. `sync` is nil in a build that has no right to use iCloud,
  /// and `hasUpdates` is false in one that cannot check updates.
  public init(
    arranger: Arranger, shortcuts: [SettingRow], sync: SyncSettings?, hasUpdates: Bool,
    hasProjectPage: Bool, appName: @escaping (AppID) -> String?
  ) {
    self.arranger = arranger
    self.shortcuts = shortcuts
    self.sync = sync
    self.hasUpdates = hasUpdates
    self.hasProjectPage = hasProjectPage
    self.appName = appName
  }

  public func hits(for query: String) -> [SettingHit] {
    SettingsSearch.hits(
      for: query, in: WindowPage.allCases.map { SettingsPageRows(page: $0, rows: rows(on: $0)) })
  }

  public func rows(on page: WindowPage) -> [SettingRow] {
    switch page {
    case .layouts: layouts
    case .general: general
    case .snapping: snapping
    case .shortcuts: [.showsOnlySet] + shortcuts + [.defaultKeys, .resetKeys]
    case .automation: scenes + profiles + appRules + [.linkActions]
    case .about: about
    }
  }

  private var layouts: [SettingRow] {
    displays + arranger.library.layouts.map(SettingRow.layout) + [.layoutNames] + spaces
  }

  private var displays: [SettingRow] {
    [.displayLayouts] + arranger.displays.map(SettingRow.display)
  }

  private var spaces: [SettingRow] {
    guard arranger.canReadSpaces else { return [] }
    guard arranger.usesSpaceLayouts else { return [.spaceLayouts] }
    return [.spaceLayouts]
      + arranger.displays.flatMap { display in
        arranger.spaces(of: display).map { SettingRow.space($0, on: display, in: arranger) }
      }
  }

  private var snapping: [SettingRow] {
    let tiling: [SettingRow] = arranger.competingTiling.isEmpty ? [] : [.tiling]
    let delay: [SettingRow] = arranger.holdPreview.isOn ? [.holdDelay] : []
    return tiling + [
      .opacity, .gap, .margin, .snapKey, .spanKey, .edges, .greenButton, .dragAnywhere,
      .restoreSize, .dividers, .ticks, .holdPreview,
    ] + delay
  }

  private var scenes: [SettingRow] {
    let library = arranger.library
    let ofProfiles = library.scenes.isEmpty ? [] : library.profiles.map(SettingRow.scene(of:))
    return library.scenes.map(SettingRow.scene) + [.saveScene] + ofProfiles
  }

  private var profiles: [SettingRow] {
    [.switchProfiles] + arranger.library.profiles.map(SettingRow.profile)
      + [.newProfile, .newEmptyProfile]
  }

  private var appRules: [SettingRow] {
    arranger.library.appRules.map { SettingRow.appRule($0, name: appName($0.app)) }
      + [.addAppRule]
  }

  private var general: [SettingRow] {
    let isSyncing = sync?.isOn == true
    return [
      .appearance, .accent, .zoneNumbers, .animation, .focusMode, .dimming, .launchAtLogin,
    ] + (sync == nil ? [] : [.sync]) + [.access, .dockIcon]
      + (isSyncing ? SyncedKind.allCases.map(SettingRow.synced) : [])
  }

  private var about: [SettingRow] {
    [.version] + (hasUpdates ? [.automaticUpdates] : []) + [.tour]
      + (hasProjectPage ? [.projectPage] : []) + [.diagnostics, .licenses]
  }
}
