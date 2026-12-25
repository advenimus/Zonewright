import Library
import ZoneModel

/// What the Shortcuts section and its notice say.
enum ShortcutsText {
  static let pausedTitle = "Shortcuts paused for VoiceOver"
  static let pausedExplanation =
    "VoiceOver uses Control Option, so the default shortcuts with those keys are off."
  static let useControlCommand = "Use Control Command"

  static func refused(_ count: Int) -> String {
    count == 1
      ? "macOS did not register 1 shortcut. It is marked below."
      : "macOS did not register \(count) shortcuts. They are marked below."
  }

  static let notRegistered = "macOS did not register this. Try other keys."
  static let paused = "Paused while VoiceOver is on."
  static let usedByMacOS = "macOS uses these keys too."
  static let defaultKeysNote = "Pick Control Command if you use VoiceOver."
  static let noMatch = "No action matches. Try a shorter word."
  static let noneSet = "No action has a shortcut."

  static func set(_ count: Int) -> String {
    count == 0 ? "None set" : "\(count) set"
  }

  static func warnings(_ count: Int) -> String {
    count == 1 ? "1 warning" : "\(count) warnings"
  }

  static func changes(_ count: Int) -> String {
    switch count {
    case 0: "Every shortcut is the one it came with."
    case 1: "1 shortcut is your own."
    default: "\(count) shortcuts are your own."
    }
  }

  static func used(_ keys: String, by action: String) -> String {
    "\(keys) is used by \(action)"
  }

  static func move(to action: String, from owner: String) -> String {
    "Move it to \(action)? \(owner) will have no shortcut."
  }

  static func message(for error: LibraryError) -> String {
    switch error {
    case .readOnly: "Changes are off, as your library file cannot be changed."
    default: "The change could not be saved. Check that your disk has room."
    }
  }
}

extension DefaultShortcutSet {
  var title: String {
    switch self {
    case .controlOption: "Control Option"
    case .controlCommand: "Control Command"
    }
  }
}
