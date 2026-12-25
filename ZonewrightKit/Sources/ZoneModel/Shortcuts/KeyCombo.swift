/// The keys held for a shortcut.
public struct KeyModifiers: OptionSet, Hashable, Sendable {
  public let rawValue: Int

  public init(rawValue: Int) {
    self.rawValue = rawValue
  }

  public static let control = KeyModifiers(rawValue: 1 << 0)
  public static let option = KeyModifiers(rawValue: 1 << 1)
  public static let shift = KeyModifiers(rawValue: 1 << 2)
  public static let command = KeyModifiers(rawValue: 1 << 3)
  public static let function = KeyModifiers(rawValue: 1 << 4)
}

/// A key pressed with others held.
public struct KeyCombo: Hashable, Sendable {
  /// The virtual key code of macOS, which names a place on the keyboard rather than a letter.
  public let keyCode: Int
  public let modifiers: KeyModifiers

  public init(keyCode: Int, modifiers: KeyModifiers) {
    self.keyCode = keyCode
    self.modifiers = modifiers
  }

  /// Whether VoiceOver takes this for one of its own commands.
  public var usesVoiceOverKeys: Bool {
    modifiers.isSuperset(of: [.control, .option])
  }
}

/// What the person chose for one action. An action with no choice has its default.
public enum ShortcutChoice: Hashable, Sendable {
  case keys(KeyCombo)
  /// No shortcut, also when the action has a default.
  case unbound

  public var keys: KeyCombo? {
    if case .keys(let keys) = self { keys } else { nil }
  }
}
