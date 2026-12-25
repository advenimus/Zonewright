import Arranging
import Library
import ZoneModel

/// What the Scenes section says.
enum ScenesText {
  static let empty = """
    Arrange your windows the way you like, then save them. One click brings them back.
    """

  static let explanation = """
    A scene keeps where your windows are: the app, the display and the place, never a window's title. \
    Restoring moves the windows back and shows those that are hidden or minimized.
    """

  static let profileExplanation = """
    A scene chosen here is restored each time Zonewright or you switch to that display profile.
    """

  static func summary(of scene: SavedScene) -> String {
    let count = scene.windows.count
    let windows = count == 1 ? "1 window" : "\(count) windows"
    var names: [String] = []
    for app in scene.windows.map(\.app) {
      let name = app.appName ?? "a missing app"
      if !names.contains(name) { names.append(name) }
    }
    return "\(windows) in \(names.formatted(.list(type: .and)))"
  }

  /// A name for the next scene that no other has.
  static func suggestedName(besides scenes: [SavedScene]) -> String {
    let taken = Set(scenes.map(\.name))
    var number = scenes.count + 1
    while taken.contains("Scene \(number)") { number += 1 }
    return "Scene \(number)"
  }

  static func message(for error: LibraryError) -> String {
    switch error {
    case .readOnly: "Changes to your scenes are off."
    case .emptyName: "A scene needs a name."
    default: LayoutsText.message(for: error)
    }
  }

  /// Nil when there is nothing to say. A missing access has a notice of its own.
  static func failure(of outcome: Outcome) -> String? {
    switch outcome {
    case .refused(.notSaved): "The change could not be saved."
    case .refused(.noName): message(for: .emptyName)
    case .refused(.appNotOpened): "An app of this scene could not be opened."
    case .refused(.windowRefused): "A window would not move."
    case .nothingToDo(.noSuchScene): message(for: .noSuchScene)
    case .nothingToDo(.noWindows): "There are no windows for this scene."
    case .needsAccess(let apps) where apps.isEmpty: "Turn on access to move windows."
    case .done, .adjusted, .refused, .needsAccess, .nothingToDo: nil
    }
  }
}
