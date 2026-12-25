import Arranging
import DesktopKit
import KeyboardShortcuts
import Observation
import ZoneModel

/// Registers the shortcut of every window action with macOS. Those that move windows are on only while
/// Zonewright has access.
@MainActor
final class WindowShortcuts: AppPart {
  private let arranger: Arranger
  private let keys: ShortcutKeys
  private let commands: CommandRunner
  private var listening: Set<String> = []

  private struct Registration {
    let actions: [WindowAction]
    let shortcuts: [String: KeyCombo]
  }

  init(arranger: Arranger, keys: ShortcutKeys, commands: CommandRunner) {
    self.arranger = arranger
    self.keys = keys
    self.commands = commands
  }

  func start() {
    // What an earlier run left behind must not be registered before the library has had its say.
    register(Registration(actions: [], shortcuts: [:]))
    Task {
      var previous: [String: KeyCombo]?
      for await wanted in Observations({ [self] in wanted }) where wanted.shortcuts != previous {
        register(wanted)
        previous = wanted.shortcuts
      }
    }
  }

  private var wanted: Registration {
    let hasAccess = arranger.access.map { $0 != .none } ?? false
    let actions = keys.actions.filter { hasAccess || !$0.needsAccess }
    let names = Set(actions.map(\.id))
    return Registration(
      actions: actions, shortcuts: keys.board.registered.filter { names.contains($0.key) })
  }

  private func register(_ wanted: Registration) {
    // Removals first, so that a shortcut which moved is free for its new action.
    for name in KeyboardShortcuts.storedNames
    where wanted.shortcuts[name.rawValue]?.shortcut != name.shortcut {
      name.shortcut = nil
    }
    for action in wanted.actions {
      guard let shortcut = wanted.shortcuts[action.id]?.shortcut else { continue }
      if action.name.shortcut != shortcut { action.name.shortcut = shortcut }
      if listening.insert(action.id).inserted {
        KeyboardShortcuts.onKeyDown(for: action.name) { [commands] in commands.perform(action) }
      }
    }
    report(wanted)
  }

  /// macOS can refuse a shortcut, and the library then drops it without an error.
  private func report(_ wanted: Registration) {
    let refused = wanted.actions.filter {
      wanted.shortcuts[$0.id] != nil && !KeyboardShortcuts.isEnabled(for: $0.name)
    }
    keys.refused = Set(refused.map(\.id))
    guard !wanted.shortcuts.isEmpty else { return }
    if refused.isEmpty {
      Log.shortcuts.info("All \(wanted.shortcuts.count) shortcuts are registered.")
    } else {
      let names = refused.map(\.id).joined(separator: ", ")
      Log.shortcuts.error("Not registered: \(names, privacy: .public)")
    }
  }
}
