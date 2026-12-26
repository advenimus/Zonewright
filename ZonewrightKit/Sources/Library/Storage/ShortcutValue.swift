import ZoneModel

/// A choice of shortcut as a record holds it: a key code and what is held, or `unbound`.
struct ShortcutValue: Codable {
  private enum Modifier: String, Codable, CaseIterable {
    case control, option, shift, command, function

    var flag: KeyModifiers {
      switch self {
      case .control: .control
      case .option: .option
      case .shift: .shift
      case .command: .command
      case .function: .function
      }
    }
  }

  private var keyCode: Int?
  private var modifiers: [Modifier]?
  private var unbound: Bool?

  init(_ choice: ShortcutChoice) {
    switch choice {
    case .keys(let keys):
      keyCode = keys.keyCode
      modifiers = Modifier.allCases.filter { keys.modifiers.contains($0.flag) }
    case .unbound:
      unbound = true
    }
  }

  /// Nil when the value says neither.
  var choice: ShortcutChoice? {
    if unbound == true { return .unbound }
    guard let keyCode, UInt16(exactly: keyCode) != nil, let modifiers else { return nil }
    let held = modifiers.reduce(into: KeyModifiers()) { $0.formUnion($1.flag) }
    return .keys(KeyCombo(keyCode: keyCode, modifiers: held))
  }
}
