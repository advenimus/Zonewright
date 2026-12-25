import ZoneModel

/// The steps of the tour, in the order they are shown.
enum TourStep: Int, CaseIterable {
  case drag, keyboard, editor, greenButton

  var title: String {
    switch self {
    case .drag: "Drag a window into a zone"
    case .keyboard: "Use the keyboard"
    case .editor: "Draw your own zones"
    case .greenButton: "Use the green button"
    }
  }
}

/// The person's own keys and choices, which the tour names.
@MainActor
struct TourFacts {
  let snapKey: String
  let spanKey: String
  /// What zone 1 has to be run by.
  let zoneOne: ShortcutState
  let offersGreenButton: Bool

  /// The keys that work for zone 1 now.
  var zoneOneKeys: String? {
    if case .on(let keys) = zoneOne { keys.shortcut.description } else { nil }
  }

  private var keyboard: String {
    if let zoneOneKeys {
      "\(zoneOneKeys) puts the window you are using into zone 1. The other numbers work the same way."
    } else if case .paused = zoneOne {
      "Its usual keys are paused while VoiceOver is on. Shortcuts settings offers another set."
    } else {
      "Give each zone its own keys in Shortcuts settings, then place windows without the mouse."
    }
  }

  func text(of step: TourStep) -> String {
    switch step {
    case .drag:
      "Hold \(snapKey) while you drag a window, and drop it on a zone. Also hold \(spanKey) to "
        + "cover more than one."
    case .keyboard:
      keyboard
    case .editor:
      "Click the menu bar icon and choose Edit layouts to add, move and resize zones."
    case .greenButton:
      "Rest the pointer on a window's green button to pick a zone."
        + (offersGreenButton ? "" : " It is off now. Turn it on in Snapping settings.")
    }
  }
}
