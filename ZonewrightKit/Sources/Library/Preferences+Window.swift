import Foundation

extension Preferences {
  private static let pageKey = "windowPage"
  private static let sectionKey = "settingsSection"

  /// Where the window was left. Only its page and the section of its Settings tab are kept.
  public var windowPlace: WindowPlace {
    get {
      let saved = { (key: String) in defaults.string(forKey: key).flatMap(WindowPage.init) }
      return WindowPlace(
        page: saved(Self.pageKey) ?? .layouts, section: saved(Self.sectionKey) ?? .general)
    }
    nonmutating set {
      defaults.set(newValue.page.rawValue, forKey: Self.pageKey)
      defaults.set(newValue.section.rawValue, forKey: Self.sectionKey)
    }
  }
}
