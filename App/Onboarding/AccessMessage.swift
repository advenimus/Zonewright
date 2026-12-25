import DesktopKit

/// Why the access window is showing, and what it says.
enum AccessMessage {
  case accessNeeded
  case accessRemoved
  /// Access covers chosen apps, and the person wants to change which.
  case changeChosenApps

  var title: String {
    switch self {
    case .accessNeeded: "Let Zonewright move your windows"
    case .accessRemoved: "Zonewright can no longer move windows"
    case .changeChosenApps: "Choose which apps Zonewright can move"
    }
  }

  var explanation: String {
    switch self {
    case .accessNeeded:
      "Zonewright places windows into zones. macOS lets an app do that only after you allow it."
    case .accessRemoved:
      "Its access was turned off in System Settings. Your shortcuts are paused until you turn it "
        + "on again."
    case .changeChosenApps:
      "Zonewright can move the windows of the apps you chose. You can add more, or allow all apps."
    }
  }

  var steps: [String] {
    let open = "Open System Settings with the button below."
    let done = "You are done. This window closes by itself."
    if self == .changeChosenApps {
      return [
        open,
        "Click the info button (i) next to Zonewright.",
        "Add or remove apps, or turn on Control Your Entire Mac and All Apps.",
      ]
    }
    // macOS 27.3 renamed the page and lets people allow only some apps.
    guard #available(macOS 27.3, *) else {
      return [
        open, "Turn on Zonewright in the list. If it is not there, click + and choose it.", done,
      ]
    }
    return [
      "\(open) The page is called System & App Protection Override.",
      "Click + and choose Zonewright.",
      "Choose Override System Protections to allow all apps, or Choose Apps to allow only some.",
      done,
    ]
  }

  var note: String? {
    guard #available(macOS 27.3, *), self != .changeChosenApps else { return nil }
    return "Is Zonewright in the list already? Click the info button (i) next to it instead of +."
  }

  /// Access does not have to change here, so only the person knows when they are finished.
  var hasDoneButton: Bool { self == .changeChosenApps }
}

extension AccessMessage {
  /// Where access stands, in one line.
  static func status(of access: Access?) -> String {
    switch access {
    case nil: "Checking access"
    case Access.none?: "Access is off. Windows cannot be moved."
    case .chosenApps?: "Access is on for chosen apps"
    case .allApps?: "Access is on"
    }
  }
}
