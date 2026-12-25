import AppKit
import KeyboardShortcuts
import ZoneModel

private let heldKeys: [(KeyModifiers, NSEvent.ModifierFlags)] = [
  (.control, .control), (.option, .option), (.shift, .shift), (.command, .command),
  (.function, .function),
]

extension KeyModifiers {
  init(_ flags: NSEvent.ModifierFlags) {
    self = heldKeys.filter { flags.contains($0.1) }.reduce(into: []) { $0.formUnion($1.0) }
  }
}

extension KeyCombo {
  init(_ shortcut: KeyboardShortcuts.Shortcut) {
    self.init(keyCode: shortcut.carbonKeyCode, modifiers: KeyModifiers(shortcut.modifiers))
  }

  var shortcut: KeyboardShortcuts.Shortcut {
    let held = heldKeys.filter { modifiers.contains($0.0) }
    return KeyboardShortcuts.Shortcut(
      KeyboardShortcuts.Key(rawValue: keyCode),
      modifiers: held.reduce(into: []) { $0.formUnion($1.1) })
  }
}
