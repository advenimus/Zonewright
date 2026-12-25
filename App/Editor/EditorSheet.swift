import Foundation
import ZoneModel

/// What the editor shows over itself, one at a time.
enum EditorSheet: Identifiable {
  case newLayout
  case export
  case importing(ImportOffer)
  case importingShortcuts(ShortcutOffer)

  enum ID: Hashable {
    case newLayout, export
    case importing(UUID)
  }

  var id: ID {
    switch self {
    case .newLayout: .newLayout
    case .export: .export
    case .importing(let offer): .importing(offer.id)
    case .importingShortcuts(let offer): .importing(offer.id)
    }
  }
}

/// Layouts read from files, not yet added.
struct ImportOffer {
  let id = UUID()
  let layouts: [ZoneModel.Layout]
  /// What to say about the files that could not be read.
  let problems: [String]
}

/// Shortcuts read from another app's file, not yet taken.
struct ShortcutOffer {
  let id = UUID()
  let shortcuts: RectangleShortcuts
  /// What to say about the other files.
  let problems: [String]
}
