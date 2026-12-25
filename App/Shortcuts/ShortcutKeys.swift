import AppKit
import Arranging
import Library
import Observation
import ZoneModel

/// Which keys run which action, and the changes the person makes to that. The library keeps the
/// choices; `WindowShortcuts` registers what comes of them.
@MainActor
@Observable
final class ShortcutKeys {
  let arranger: Arranger
  private let preferences: Preferences
  @ObservationIgnored private var voiceOverWatch: NSKeyValueObservation?

  private(set) var defaultSet: DefaultShortcutSet
  var isVoiceOverOn = NSWorkspace.shared.isVoiceOverEnabled
  /// The actions whose shortcut macOS did not register.
  var refused: Set<String> = []

  init(arranger: Arranger, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.preferences = preferences
    defaultSet = preferences.defaultShortcutSet
    voiceOverWatch = NSWorkspace.shared.observe(\.isVoiceOverEnabled, options: .new) {
      [weak self] _, change in
      guard let isOn = change.newValue else { return }
      Task { @MainActor in self?.isVoiceOverOn = isOn }
    }
  }

  var groups: [WindowActionGroup] {
    WindowAction.groups(
      displays: arranger.displays, library: arranger.library)
  }

  var actions: [WindowAction] { groups.flatMap(\.actions) }

  var board: ShortcutBoard {
    ShortcutBoard(
      names: actions.map(\.id), choices: arranger.library.shortcuts, defaults: defaultSet,
      isVoiceOverOn: isVoiceOverOn)
  }

  /// What an action is called, also one that is no longer offered.
  func title(of name: String) -> String {
    actions.first { $0.id == name }?.title ?? "another action"
  }

  /// Whether the person chose this action's shortcut, rather than leaving it at its default.
  func isChosen(_ name: String) -> Bool {
    arranger.library.shortcuts[name] != nil
  }

  func record(_ keys: KeyCombo, for name: String) throws(LibraryError) {
    try arranger.library.saveShortcuts(board.changes(recording: keys, for: name))
  }

  func clear(_ name: String) throws(LibraryError) {
    try arranger.library.saveShortcuts([name: .unbound])
  }

  func reset(_ name: String) throws(LibraryError) {
    try arranger.library.saveShortcuts(board.changes(resetting: name))
  }

  func resetAll() throws(LibraryError) {
    try arranger.library.resetShortcuts()
  }

  func use(_ set: DefaultShortcutSet) {
    preferences.defaultShortcutSet = set
    defaultSet = set
  }
}
