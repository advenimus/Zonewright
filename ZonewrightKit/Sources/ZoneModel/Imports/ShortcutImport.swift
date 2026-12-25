/// What taking shortcuts from another app would do, worked out before any of it is saved.
public struct ShortcutImport: Hashable, Sendable {
  /// An action that will have other keys than now.
  public struct Change: Hashable, Sendable {
    public let name: String
    public let from: KeyCombo?
    public let to: KeyCombo

    public init(name: String, from: KeyCombo?, to: KeyCombo) {
      self.name = name
      self.from = from
      self.to = to
    }
  }

  /// An action that will not have the keys it has now, or that the file gives it.
  public enum Clash: Hashable, Sendable {
    case loses(name: String, keys: KeyCombo, to: String)
    /// The file gives these keys to two actions, and only one can have them.
    case shared(name: String, keys: KeyCombo, with: String)
  }

  public let changes: [Change]
  public let clashes: [Clash]
  /// How many actions already have the keys the file gives them.
  public let alreadySet: Int
  /// What is to be saved, as `ShortcutChoice` for each name.
  public let choices: [String: ShortcutChoice?]
}

extension ShortcutBoard {
  /// What giving each action named the keys wanted for it would do. Names not on the board are
  /// left out.
  public func importing(_ wanted: [String: KeyCombo]) -> ShortcutImport {
    var owners: [KeyCombo: String] = [:]
    var shared: [ShortcutImport.Clash] = []
    var moved: [(name: String, keys: KeyCombo)] = []
    var alreadySet = 0
    for name in names {
      guard let keys = wanted[name] else { continue }
      if let owner = owners[keys] {
        shared.append(.shared(name: name, keys: keys, with: owner))
        continue
      }
      owners[keys] = name
      if state(of: name).keys == keys {
        alreadySet += 1
      } else {
        moved.append((name, keys))
      }
    }
    var choices: [String: ShortcutChoice?] = [:]
    for (name, keys) in moved {
      for (other, choice) in changes(recording: keys, for: name) where other != name {
        choices[other] = choice
      }
    }
    // After what others lose, as an action may give up its keys and get new ones.
    for (name, keys) in moved { choices[name] = .keys(keys) }
    let after = applying(choices)
    var changed: [ShortcutImport.Change] = []
    var lost: [ShortcutImport.Clash] = []
    for name in names {
      let from = state(of: name).keys
      let to = after.state(of: name).keys
      guard from != to else { continue }
      if let to {
        changed.append(ShortcutImport.Change(name: name, from: from, to: to))
      } else if let from, let owner = after.owner(of: from, besides: name) {
        lost.append(.loses(name: name, keys: from, to: owner))
      }
    }
    return ShortcutImport(
      changes: changed, clashes: lost + shared, alreadySet: alreadySet, choices: choices)
  }
}
