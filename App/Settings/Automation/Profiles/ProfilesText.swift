import Library
import ZoneModel

/// What is said about display profiles.
enum ProfilesText {
  static let note = "Remember your layouts for the desk, the road, or anywhere else."
  static let empty = """
    Zonewright uses one set of layouts everywhere now. Add a profile when you want another set at \
    another desk.
    """
  static let switchNote = "Uses the one that fits the most connected displays."

  static var help: String {
    "\(explanation)\n\n\(ScenesText.profileExplanation)"
  }

  static let explanation = """
    A profile is for the displays connected when you make it. Zonewright uses the one that fits the \
    most connected displays. Your choice of layouts goes into the profile in use.
    """

  static func summary(of profile: DisplayProfile, connected: [DisplayID]) -> String {
    let count = profile.displays.count
    guard count > 0 else { return "For any displays" }
    let displays = count == 1 ? "For 1 display" : "For \(count) displays"
    guard !profile.displays.isSubset(of: connected) else { return displays }
    return "\(displays). Not all connected."
  }

  static func message(for error: LibraryError) -> String {
    switch error {
    case .readOnly: "Changes to your display profiles are off."
    case .emptyName: "A profile needs a name."
    default: LayoutsText.message(for: error)
    }
  }
}
