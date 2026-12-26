/// What one action has to be run by.
public enum ShortcutState: Hashable, Sendable {
  case unset
  case on(KeyCombo)
  /// A Control Option default, held back while VoiceOver is on.
  case paused(KeyCombo)
  /// Another action has these keys.
  case taken(KeyCombo, by: String)

  /// The keys the action has, or nil when it has none of its own.
  public var keys: KeyCombo? {
    switch self {
    case .on(let keys), .paused(let keys): keys
    case .unset, .taken: nil
    }
  }
}

/// Which shortcut each action has, from the choices and the defaults, and what a new choice does to
/// the others. No two actions have the same one.
public struct ShortcutBoard: Hashable, Sendable {
  /// The actions in the order shown, which settles who has a shortcut that two ask for.
  let names: [String]
  private let choices: [String: ShortcutChoice]
  private let defaults: DefaultShortcutSet
  private let isVoiceOverOn: Bool
  private let states: [String: ShortcutState]

  public init(
    names: [String], choices: [String: ShortcutChoice], defaults: DefaultShortcutSet,
    isVoiceOverOn: Bool
  ) {
    self.names = names
    self.choices = choices
    self.defaults = defaults
    self.isVoiceOverOn = isVoiceOverOn
    var states: [String: ShortcutState] = [:]
    var owners: [KeyCombo: String] = [:]
    let claim = { (name: String, keys: KeyCombo, state: ShortcutState) in
      if let owner = owners[keys] {
        states[name] = .taken(keys, by: owner)
      } else {
        owners[keys] = name
        states[name] = state
      }
    }
    // What was chosen is claimed first, so that no default gets in its way.
    for name in names {
      if let keys = choices[name]?.keys { claim(name, keys, .on(keys)) }
    }
    for name in names where choices[name] == nil {
      guard let keys = defaults.keys(for: name) else { continue }
      claim(name, keys, isVoiceOverOn && keys.usesVoiceOverKeys ? .paused(keys) : .on(keys))
    }
    self.states = states
  }

  /// The board as it would be with these changes saved.
  func applying(_ changes: [String: ShortcutChoice?]) -> ShortcutBoard {
    var chosen = choices
    for (name, choice) in changes { chosen[name] = choice }
    return ShortcutBoard(
      names: names, choices: chosen, defaults: defaults, isVoiceOverOn: isVoiceOverOn)
  }

  public func state(of name: String) -> ShortcutState {
    states[name] ?? .unset
  }

  /// What is to be registered with macOS.
  public var registered: [String: KeyCombo] {
    states.compactMapValues { state in
      if case .on(let keys) = state { keys } else { nil }
    }
  }

  public var hasPausedShortcuts: Bool {
    states.values.contains { if case .paused = $0 { true } else { false } }
  }

  /// The other action that has these keys, if any.
  public func owner(of keys: KeyCombo, besides name: String) -> String? {
    names.first { $0 != name && state(of: $0).keys == keys }
  }

  /// The action that would have to give up a shortcut for this one to go back to its default.
  public func owner(ofDefaultFor name: String) -> String? {
    guard let keys = defaults.keys(for: name) else { return nil }
    return owner(of: keys, besides: name)
      ?? names.first { $0 != name && choices[$0]?.keys == keys }
  }

  /// The choices to save when the person records keys for an action. Whatever else had them loses
  /// them.
  public func changes(recording keys: KeyCombo, for name: String) -> [String: ShortcutChoice?] {
    var changes: [String: ShortcutChoice?] = [name: .keys(keys)]
    for other in names where other != name {
      if choices[other]?.keys == keys || state(of: other).keys == keys {
        changes[other] = .unbound
      }
    }
    return changes
  }

  /// The choices to save to give an action its default again. A nil choice is taken away.
  public func changes(resetting name: String) -> [String: ShortcutChoice?] {
    guard let keys = defaults.keys(for: name) else { return [name: ShortcutChoice?.none] }
    var reset = changes(recording: keys, for: name)
    reset.updateValue(nil, forKey: name)
    return reset
  }
}
