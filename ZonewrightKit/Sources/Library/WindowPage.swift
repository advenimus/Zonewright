/// A page of the Zonewright window.
public enum WindowPage: String, CaseIterable, Sendable {
  case layouts, general, snapping, shortcuts, automation, about

  /// The sections of the Settings tab, from top to bottom.
  public static let settings: [WindowPage] = [
    .general, .snapping, .shortcuts, .automation, .about,
  ]

  public var tab: WindowTab { self == .layouts ? .layouts : .settings }

  public var title: String {
    switch self {
    case .layouts: "Layouts"
    case .general: "General"
    case .snapping: "Snapping"
    case .shortcuts: "Shortcuts"
    case .automation: "Automation"
    case .about: "About"
    }
  }
}

public enum WindowTab: CaseIterable, Sendable {
  case layouts, settings

  public var title: String {
    switch self {
    case .layouts: "Layouts"
    case .settings: "Settings"
    }
  }
}
