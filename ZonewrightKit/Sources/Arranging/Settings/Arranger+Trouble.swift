import DesktopKit
import Library

extension Arranger {
  /// The sections of the settings that say on top what is wrong now. `pausesShortcuts` is whether
  /// VoiceOver keeps some shortcuts from working.
  public func sectionsWithTrouble(pausesShortcuts: Bool) -> Set<WindowPage> {
    var pages: Set<WindowPage> = []
    if !competingTiling.isEmpty { pages.insert(.snapping) }
    if pausesShortcuts { pages.insert(.shortcuts) }
    if access == Access.none { pages.insert(.general) }
    return pages
  }
}
