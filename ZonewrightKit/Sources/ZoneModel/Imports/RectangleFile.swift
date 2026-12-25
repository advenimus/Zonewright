import Foundation

/// What a Rectangle config file holds, in the terms of this app.
public struct RectangleShortcuts: Hashable, Sendable {
  /// The keys for each action here that does what one in the file does, by shortcut name.
  public let keys: [String: KeyCombo]
  /// The actions of the file that nothing here does, in plain words.
  public let unmatched: [String]
  /// The actions here whose keys in the file cannot be a shortcut.
  public let unusable: [String]

  public init(keys: [String: KeyCombo], unmatched: [String], unusable: [String]) {
    self.keys = keys
    self.unmatched = unmatched
    self.unusable = unusable
  }
}

/// The JSON that Rectangle exports. Only its shortcuts are read.
enum RectangleFile {
  static let bundleID = "com.knollsoft.Rectangle"

  private static let maximumActions = 500
  private static let maximumActionLength = 60
  private static let keyCodes = 0...127
  private static let functionKeys: Set = [
    122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90,
  ]

  /// The bits of the modifier flags of macOS. Others, such as Fn, say nothing about a shortcut.
  private static let flags: [(UInt, KeyModifiers)] = [
    (1 << 17, .shift), (1 << 18, .control), (1 << 19, .option), (1 << 20, .command),
  ]

  /// Rectangle's name of each action, and ours.
  private static let names = [
    "leftHalf": "leftHalf", "rightHalf": "rightHalf", "topHalf": "topHalf",
    "bottomHalf": "bottomHalf", "firstThird": "firstThird", "centerThird": "centerThird",
    "lastThird": "lastThird", "maximize": "fill", "almostMaximize": "almostMaximize",
    "maximizeHeight": "maximizeHeight", "maximizeWidth": "maximizeWidth", "center": "center",
    "larger": "larger", "smaller": "smaller", "restore": "restoreLast",
    "previousDisplay": "previousDisplay", "nextDisplay": "nextDisplay",
  ]

  private struct Content: Decodable {
    let shortcuts: [String: Entry]
  }

  private struct Entry: Decodable {
    let keyCode: Int
    let modifierFlags: UInt
  }

  static func shortcuts(in data: Data) throws(LayoutFileError) -> RectangleShortcuts {
    guard let content = try? JSONDecoder().decode(Content.self, from: data) else {
      throw .damaged
    }
    let found = content.shortcuts
    guard !found.isEmpty else { throw .noShortcuts }
    guard found.count <= maximumActions, found.allSatisfy({ isSound($0.key, $0.value) }) else {
      throw .damaged
    }
    var keys: [String: KeyCombo] = [:]
    var unmatched: [String] = []
    var unusable: [String] = []
    for (action, entry) in found.sorted(by: { $0.key < $1.key }) {
      guard let name = names[action] else {
        unmatched.append(words(action))
        continue
      }
      let combo = combo(entry)
      // Without one of these, a key would be taken from all typing.
      if combo.modifiers.isDisjoint(with: [.control, .option, .command]),
        !functionKeys.contains(combo.keyCode)
      {
        unusable.append(name)
      } else {
        keys[name] = combo
      }
    }
    return RectangleShortcuts(keys: keys, unmatched: unmatched, unusable: unusable)
  }

  /// A name is shown to the person, so it is held to what Rectangle's names are made of.
  private static func isSound(_ action: String, _ entry: Entry) -> Bool {
    !action.isEmpty && action.utf8.count <= maximumActionLength
      && action.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
      && keyCodes.contains(entry.keyCode)
  }

  private static func combo(_ entry: Entry) -> KeyCombo {
    KeyCombo(
      keyCode: entry.keyCode,
      modifiers: flags.reduce(into: []) { held, flag in
        if entry.modifierFlags & flag.0 != 0 { held.insert(flag.1) }
      })
  }

  /// "firstTwoThirds" as "First two thirds".
  private static func words(_ action: String) -> String {
    let spaced = action.reduce(into: "") { text, character in
      if character.isUppercase, !text.isEmpty { text.append(" ") }
      text.append(contentsOf: character.lowercased())
    }
    return spaced.prefix(1).uppercased() + spaced.dropFirst()
  }
}
