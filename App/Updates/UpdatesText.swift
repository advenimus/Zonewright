/// What Zonewright says about its updates.
enum UpdatesText {
  static let reminder = "You can also find it behind the menu bar icon."
  static let show = "Show Update"
  static let explanation =
    "Zonewright looks for a newer release once a day, and asks before it installs one."

  static func available(_ version: String) -> String {
    "Zonewright \(version) is available"
  }
}
