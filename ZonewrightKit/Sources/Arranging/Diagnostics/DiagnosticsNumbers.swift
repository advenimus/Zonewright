import DesktopKit
import Library
import ZoneModel

/// The number that stands in a report for each thing that has a name or an identifier.
@MainActor
struct DiagnosticsNumbers {
  private let layouts: [LayoutID]
  private let displays: [DisplayID]
  private let scenes: [SceneID]
  private let profiles: [ProfileID]

  init(library: Library, displays: [Display]) {
    layouts = library.layouts.map(\.id)
    self.displays = displays.map(\.id)
    scenes = library.scenes.map(\.id)
    profiles = library.profiles.map(\.id)
  }

  func layout(_ id: LayoutID) -> Int? { number(of: id, in: layouts) }

  func describe(_ display: DisplayID) -> String {
    describe("display", displays.firstIndex(of: display))
  }

  /// A shortcut's name, with what it is for told by number.
  func describe(shortcut name: String) -> String {
    if let zone = ShortcutName.displayZone(in: name) {
      let display = displays.firstIndex { ShortcutName.moveToZone(zone.number, on: $0) == name }
      return "\(ShortcutName.moveToZone(zone.number)), \(describe("display", display))"
    }
    let named: [(prefix: String, word: String, names: [String])] = [
      ("switchLayout", "layout", layouts.map(ShortcutName.switchLayout)),
      ("restoreScene", "scene", scenes.map(ShortcutName.restoreScene)),
      ("activateProfile", "profile", profiles.map(ShortcutName.activateProfile)),
    ]
    for kind in named where name.hasPrefix("\(kind.prefix)-") {
      return "\(kind.prefix), \(describe(kind.word, kind.names.firstIndex(of: name)))"
    }
    return name
  }

  private func describe(_ word: String, _ index: Int?) -> String {
    index.map { "\(word) \($0 + 1)" } ?? "a \(word) that is not there"
  }

  private func number<ID: Equatable>(of id: ID, in ids: [ID]) -> Int? {
    ids.firstIndex(of: id).map { $0 + 1 }
  }
}
