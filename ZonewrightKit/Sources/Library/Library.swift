import Foundation
import Observation
import ZoneModel

/// Everything Zonewright saves. Nothing else writes its files.
///
/// Layouts, scenes, app rules and shortcuts are in a file that `CloudSync` keeps the same on every Mac.
/// Which layout each display and Space uses is in a file that stays on this Mac.
///
/// Another running copy may use the same folder. Each change is made to what the files hold at that
/// moment, and what the other copy changed shows from then on.
@MainActor
@Observable
public final class Library {
  /// In their order. Never empty.
  public private(set) var layouts: [Layout] = []
  public private(set) var notices: [LibraryNotice] = []
  /// What the person chose for each action that has a choice, by the name of the action.
  public private(set) var shortcuts: [String: ShortcutChoice] = [:]
  /// Layout ids by display id, as saved.
  /// The built-in one first, then the others in the order they were made. Never empty.
  public private(set) var profiles: [DisplayProfile] = []
  /// The profile that says which layout each display uses.
  public private(set) var activeProfile = ProfileID.default
  /// In the order they were made.
  public private(set) var scenes: [SavedScene] = []
  /// In the order they were made, at most one for each app.
  public private(set) var appRules: [AppRule] = []
  /// Those that fill their empty zones with new windows.
  private(set) var autoFillLayouts: Set<LayoutID> = []
  /// The scene ids by profile id, as saved.
  private(set) var profileScenes: [String: String] = [:]
  /// The layout ids of the active profile by display id, as saved.
  private(set) var assignments: [String: String] = [:]
  /// The layout ids chosen for each Space, by display id, as saved.
  private(set) var spaceLayouts: [SpaceID: [String: String]] = [:]
  /// Whether the layouts can be shown but not changed.
  public private(set) var isReadOnly = false

  @ObservationIgnored private var layoutFile: RecordFile
  @ObservationIgnored private(set) var displayFile: RecordFile
  /// Called after each change to the file that syncs, also one another running copy made.
  @ObservationIgnored var onLayoutFileChange: (() -> Void)?
  @ObservationIgnored private var changeListeners: [() -> Void] = []
  @ObservationIgnored let startingLayouts: [Layout]
  @ObservationIgnored private let device: String
  @ObservationIgnored let now: () -> Date
  @ObservationIgnored let forms: RecordForms

  /// Reads the files in a folder. `startingLayouts` is what a first run begins with.
  public convenience init(
    folder: URL, device: String, now: @escaping () -> Date = { Date() },
    startingLayouts: [Layout] = Layout.starting
  ) {
    self.init(
      folder: folder, device: device, now: now, startingLayouts: startingLayouts, forms: .current)
  }

  package init(
    folder: URL, device: String, now: @escaping () -> Date,
    startingLayouts: [Layout] = Layout.starting, forms: RecordForms
  ) {
    self.device = device
    self.now = now
    self.forms = forms
    self.startingLayouts = startingLayouts
    let longAgo = Stamp(modified: Stamp.longAgo, device: device)
    layoutFile = RecordFile(.layouts, in: folder, forms: forms, now: now()) {
      records throws(LibraryError) in
      try records.addStartingLayoutsIfNone(startingLayouts, longAgo)
    }
    displayFile = RecordFile(.displayChoices, in: folder, forms: forms, now: now())
    showFiles()
  }

  /// Calls `action` after each change to a layout, to what a display or Space uses, or to what
  /// happens to the windows of some apps and to new ones.
  public func onChange(_ action: @escaping () -> Void) {
    changeListeners.append(action)
  }

  private func reportChange() {
    for listener in changeListeners { listener() }
  }

  func visibleLayouts(in records: RecordList) -> [Layout] {
    let saved = records.layouts
    return saved.isEmpty ? startingLayouts : saved
  }

  private func showFiles() {
    layouts = visibleLayouts(in: layoutFile.records)
    shortcuts = layoutFile.records.shortcuts
    let active = displayFile.records.activeProfile
    profiles = displayFile.records.profiles.map(\.profile)
    activeProfile = active.profile.id
    assignments = active.value.layouts
    scenes = layoutFile.records.scenes
    appRules = layoutFile.records.appRules
    autoFillLayouts = layoutFile.records.autoFillLayouts
    profileScenes = displayFile.records.profileScenes
    spaceLayouts = displayFile.records.spaceLayouts
    isReadOnly = !layoutFile.isWritable
    notices = [layoutFile, displayFile].compactMap { file in
      file.problem.map { LibraryNotice(file: file.name, problem: $0) }
    }
  }

  /// An edit of the records of one file, with the stamp for what it puts there.
  typealias Edit<Result> = (inout RecordList, Stamp) throws(LibraryError) -> Result

  func changeLayouts<Result>(_ edit: Edit<Result>) throws(LibraryError) -> Result {
    try change(\.layoutFile, edit)
  }

  func changeDisplays<Result>(_ edit: Edit<Result>) throws(LibraryError) -> Result {
    try change(\.displayFile, edit)
  }

  // A display choice can refer to layouts or scenes another copy changed. Both files share the lock.
  func changeDisplayChoice<Result>(
    _ edit: (inout RecordList, Stamp, RecordList) throws(LibraryError) -> Result
  ) throws(LibraryError) -> Result {
    try changeDisplays { saved, stamp throws(LibraryError) in
      if layoutFile.isWritable { layoutFile.loadUnderLock(now: stamp.modified) }
      return try edit(&saved, stamp, layoutFile.records)
    }
  }

  private func change<Result>(
    _ file: ReferenceWritableKeyPath<Library, RecordFile>, _ edit: Edit<Result>
  ) throws(LibraryError) -> Result {
    let before = (layouts, assignments, spaceLayouts, appRules, autoFillLayouts)
    let entries = layoutFile.records.entries
    defer {
      showFiles()
      if layoutFile.records.entries != entries { onLayoutFileChange?() }
      if (layouts, assignments, spaceLayouts, appRules, autoFillLayouts) != before {
        reportChange()
      }
    }
    let stamp = Stamp(modified: now(), device: device)
    return try self[keyPath: file].change(now: stamp.modified) { records throws(LibraryError) in
      try edit(&records, stamp)
    }
  }
}
