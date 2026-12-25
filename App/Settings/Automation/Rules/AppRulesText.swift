import Arranging
import Library

/// What the App Rules section says.
enum AppRulesText {
  static let note = "Open an app in the same zone each time, or leave it alone."
  static let empty = """
    No app has a rule. Add one to always open it in its zone, or to have Zonewright ignore it.
    """
  static let notHere = "This app is not on this Mac."

  static let chooseZone = "Choose a zone"

  static func place(_ number: Int, of layout: String) -> String {
    "Zone \(number) of \(layout)"
  }

  static var help: String {
    "\(explanation)\n\n\(placingExplanation)"
  }

  static func message(for trouble: AppRuleTrouble) -> String {
    switch trouble {
    case .appNotHere: notHere
    case .lostZone: lostZone
    case .missingDisplay: missingDisplay
    case .noAccess: noAccess
    }
  }

  static let explanation = """
    Zonewright leaves the windows of an ignored app alone when you drag them, fill a layout or restore \
    a scene. Your shortcuts still move them.
    """

  static let placingExplanation = """
    A window goes to its zone once, when it opens. Windows that an app brings back as it starts stay \
    where they were.
    """

  static let lostZone = "Its zone was deleted, so this rule does nothing. Choose another zone."
  static let missingDisplay =
    "Its display is not connected. Until it is, windows go to the main display."
  static let noAccess = """
    Zonewright has no access to this app, so this rule does nothing yet. Click the icon in the \
    menu bar while the app is in front to give it access.
    """
  static let noIdentifier = "That app does not say what it is called, so it cannot have a rule."
  static let noZones = "None of your layouts has a zone. Add one in the layout editor first."

  static func message(for error: LibraryError) -> String {
    switch error {
    case .readOnly: "Changes to your app rules are off."
    default: LayoutsText.message(for: error)
    }
  }
}
