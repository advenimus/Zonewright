import Arranging
import Library
import ZoneModel

/// What is said when a choice of layout or profile for a display did not go well.
enum DisplaysText {
  /// Nil when there is nothing to say.
  static func failure(of outcome: Outcome) -> String? {
    switch outcome {
    case .refused(.notSaved): "The change could not be saved."
    case .nothingToDo(.noSuchProfile): LayoutsText.message(for: .noSuchProfile)
    case .nothingToDo(.noSuchLayout): LayoutsText.message(for: .noSuchLayout)
    case .nothingToDo(.noSuchSpace): "That Space is no longer there."
    case .done, .adjusted, .refused, .needsAccess, .nothingToDo: nil
    }
  }
}
