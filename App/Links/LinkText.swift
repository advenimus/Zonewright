import Library

/// What action links say.
enum LinkText {
  static let explanation = """
    Links that start with zonewright://run can then move the window in front to a zone, switch a \
    layout or run a scene. Any web page or app can open such a link.
    """

  static let offTitle = "Link actions are off"
  static let offExplanation = """
    A link asked Zonewright to do something, and nothing was done. To let links do this, turn on \
    \(SettingRow.linkActions.title) in Settings, under Automation.
    """

  static let failureTitle = "The link did not work"
  static let unusable = "Zonewright can't use this link. It may be damaged or mistyped."
}
