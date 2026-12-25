import Arranging
import Library
import ZoneModel

/// What the Layouts tab says.
enum LayoutsText {
  static func message(for notice: LibraryNotice) -> String {
    let isLayouts = notice.file == .layouts
    let file =
      isLayouts
      ? "Your layouts file" : "The file that says which layout each display and Space uses"
    switch notice.problem {
    case .restored:
      return "\(file) was damaged. Zonewright loaded the last good copy and kept the damaged file."
    case .restoredMissing:
      return "\(file) was missing. Zonewright loaded the last good copy."
    case .startedOver:
      let now = isLayouts ? "You have the starting layouts" : "Each display uses the first layout"
      return "\(file) was damaged and there was no good copy. \(now). The damaged file was kept."
    case .newerVersion:
      return
        "\(file) is from a newer Zonewright. It cannot be changed here, and some of it may not show."
    case .unreadable:
      return "\(file) could not be read, so changes to it are off."
    case .unreadableShowingLastGood:
      return
        "\(file) could not be read. Zonewright is showing the last good copy, and changes are off."
    }
  }

  static func message(for error: LibraryError) -> String {
    switch error {
    case .readOnly: "Changes to your layouts are off."
    case .noSuchLayout: "That layout is no longer there."
    case .lastLayout: "You need at least one layout."
    case .noSuchZone: "That zone is no longer there."
    case .noSuchProfile: "That profile is no longer there."
    case .lastProfile: "You need at least one profile."
    case .noSuchScene: "That scene is no longer there."
    case .emptyName: "A layout needs a name."
    case .saveFailed: "The change could not be saved. Check that your disk has room."
    }
  }

  static func inThisSpace(_ layout: String) -> String { "\(layout), only in this Space" }

  static func added(_ layout: String) -> String { "\(layout) added" }

  static func lostLayout(of display: String, nowUsing layout: String) -> String {
    "The layout for \(display) was deleted. It now uses \(layout)."
  }

  @MainActor
  static func deleteWarning(for layout: ZoneModel.Layout, of arranger: Arranger) -> String {
    let fallback = arranger.library.layouts.first { $0.id != layout.id }?.name ?? ""
    return deleteWarning(
      displays: names(using: layout, of: arranger), fallback: fallback,
      spaces: arranger.spacesLosing(layout.id),
      rules: arranger.library.rules(placingIn: layout).count)
  }

  @MainActor
  static func names(using layout: ZoneModel.Layout, of arranger: Arranger) -> [String] {
    arranger.displays.filter { arranger.library.layout(for: $0.id).id == layout.id }.map(\.name)
  }

  /// What to say before a layout is deleted that the named displays, and a number of Spaces and app
  /// rules, use.
  static func deleteWarning(
    displays: [String], fallback: String, spaces: Int, rules: Int
  ) -> String {
    var sentences: [String] = []
    if !displays.isEmpty {
      let names = displays.formatted(.list(type: .and))
      let verb = displays.count == 1 ? "uses" : "use"
      sentences.append("\(names) \(verb) this layout and will use \(fallback) instead.")
    }
    if spaces > 0 {
      let use = spaces == 1 ? "1 Space has" : "\(spaces) Spaces have"
      sentences.append("\(use) this layout and will use that of the display instead.")
    }
    if rules > 0 {
      let use = rules == 1 ? "1 app rule needs" : "\(rules) app rules need"
      sentences.append("\(use) a zone of this layout and will do nothing until you choose another.")
    }
    return (sentences + ["You cannot undo this."]).joined(separator: " ")
  }
}
