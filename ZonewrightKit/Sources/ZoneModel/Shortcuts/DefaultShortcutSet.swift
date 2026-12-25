/// The keys the default shortcuts are held with.
public enum DefaultShortcutSet: String, CaseIterable, Sendable {
  case controlOption
  /// For VoiceOver users, as VoiceOver takes Control Option for itself.
  case controlCommand

  private var base: KeyModifiers {
    switch self {
    case .controlOption: [.control, .option]
    case .controlCommand: [.control, .command]
    }
  }

  /// Nil for an action that starts with no shortcut.
  public func keys(for name: String) -> KeyCombo? {
    if self == .controlCommand, let other = Self.otherKeys[name] {
      return KeyCombo(keyCode: other, modifiers: base)
    }
    guard let (key, extra) = Self.defaults[name] else { return nil }
    return KeyCombo(keyCode: key, modifiers: base.union(extra))
  }

  /// Each default as its key code and what is held besides Control Option.
  private static let defaults: [String: (Int, KeyModifiers)] = {
    var all: [String: (Int, KeyModifiers)] = [
      "fill": (3, []), "center": (8, []), "cycleLayout": (37, []),
      "nextWindow": (50, []), "previousWindow": (50, .shift),
      "maximizeHeight": (4, []), "maximizeWidth": (13, []), "almostMaximize": (46, []),
      "restoreLast": (51, []), "larger": (24, []), "smaller": (27, []),
      "showPalette": (5, []), "toggleFocusMode": (47, []),
      "previousDisplay": (123, .command), "nextDisplay": (124, .command),
    ]
    for (index, key) in [18, 19, 20, 21, 23, 22, 26, 28, 25].enumerated() {
      all[ShortcutName.moveToZone(index + 1)] = (key, [])
    }
    for (side, arrow) in [("Left", 123), ("Right", 124), ("Up", 126), ("Down", 125)] {
      all["step\(side)"] = (arrow, [])
      all["expand\(side)"] = (arrow, .shift)
    }
    return all
  }()

  /// Where Control Command needs another key: Return for fill, as Control Command F is full screen,
  /// and the bracket keys for the displays, as Command is already held for the arrows.
  private static let otherKeys = ["fill": 36, "previousDisplay": 33, "nextDisplay": 30]
}
