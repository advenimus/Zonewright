import Arranging
import Foundation
import Library
import ZoneModel

/// Puts the app together: starts its parts, and opens its windows.
@MainActor
final class AppController {
  let arranger: Arranger
  /// Nil in a build that cannot check updates.
  let updates = AppUpdates()
  let commands: CommandRunner
  let shortcuts: ShortcutKeys
  private let accessGuide: AccessGuide
  private let window: MainWindow
  private let linkNotices = LinkNotices()
  private let parts: [any AppPart]
  private lazy var panel = MenuBarPanel(controller: self)

  init(arranger: Arranger) {
    self.arranger = arranger
    let preferences = Preferences()
    arranger.switchesProfiles = preferences.switchesProfiles
    arranger.usesSpaceLayouts = preferences.usesSpaceLayouts
    arranger.showsLayoutNames = preferences.showsLayoutNames
    // Set here, as a link that starts the app can arrive before `start`.
    arranger.runsLinkActions = preferences.runsLinkActions
    commands = CommandRunner(arranger: arranger)
    accessGuide = AccessGuide(arranger: arranger)
    shortcuts = ShortcutKeys(arranger: arranger)
    let sync = ICloudStore().map { CloudSync(library: arranger.library, cloud: $0) }
    let tour = TourGuide(arranger: arranger, keys: shortcuts)
    window = MainWindow(
      arranger: arranger, shortcuts: shortcuts, tour: tour, sync: sync, updates: updates)
    let always: [any AppPart] = [
      LookKeeper(),
      FocusReturn(updates: updates),
      tour,
      SnapSettingsKeeper(arranger: arranger),
      commands,
      accessGuide,
      WindowShortcuts(arranger: arranger, keys: shortcuts, commands: commands),
      VoiceOverNotice(keys: shortcuts),
      OverlayPanels(arranger: arranger),
      DividerPanel(arranger: arranger),
      PaletteWindow(arranger: arranger, commands: commands),
      LayoutNamePanels(arranger: arranger),
      DragChordSetting(arranger: arranger),
      PickerPanel(arranger: arranger, commands: commands),
      GreenButtonSetting(arranger: arranger),
      HoldPreviewSetting(arranger: arranger),
      FocusModeSetting(arranger: arranger),
    ]
    let bySigning: [(any AppPart)?] = [sync, updates]
    parts = always + bySigning.compactMap { $0 }
  }

  func start() {
    for part in parts { part.start() }
    panel.start()
    Task { await arranger.followDesktop() }
    // A damaged or newer file has to be told about, not only logged.
    if !arranger.library.notices.isEmpty { showLayouts() }
  }

  func showAccessWindow() {
    accessGuide.showWindow()
  }

  /// Opens the window where it was left.
  func showWindow() {
    window.show()
  }

  func showLayouts() {
    window.showLayouts()
  }

  /// Asks what a new layout starts from.
  func offerNewLayout() {
    window.showLayouts().sheet = .newLayout
  }

  /// Shows the copy among the layouts.
  func duplicateLayout(_ layout: LayoutID) {
    window.showLayouts().duplicateLayout(layout)
  }

  func showEditor(of layout: LayoutID) {
    window.showEditor(of: layout)
  }

  /// Opens a page, or the last section of the settings when none is given.
  func showSettings(_ page: WindowPage? = nil, at row: SettingRow? = nil) {
    window.showSettings(page, at: row)
  }

  /// Opens the layouts to show what is in the files or a layout link before any of it is added, and
  /// runs what an action link asks for.
  func open(_ urls: [URL]) {
    let files = urls.filter(\.isFileURL)
    if !files.isEmpty { window.showLayoutsTab().offerImport(of: files) }
    if let link = urls.first(where: { $0.scheme == "zonewright" }) {
      Task { await follow(link.absoluteString) }
    }
  }

  private func follow(_ link: String) async {
    let result = await arranger.follow(link)
    if case .layout(let linked) = result {
      window.showLayoutsTab().offer(linked)
    } else {
      linkNotices.tell(of: result) { [weak self] in
        self?.showSettings(.automation, at: .linkActions)
      }
    }
  }
}
