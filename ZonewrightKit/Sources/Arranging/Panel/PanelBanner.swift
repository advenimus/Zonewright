import DesktopKit
import Library
import ZoneModel

/// What the panel says on top when something needs the person.
public enum PanelBanner: Hashable, Sendable {
  case accessOff
  /// A command was for an app that Zonewright may not control.
  case accessAsked(AccessRequest)
  case libraryProblem(LibraryNotice)
  /// Access is on for chosen apps, and the one in front is not among them.
  case windowNotAllowed(AppID?)
  /// The layout that a display used is gone.
  case lostLayout(DisplayID)
  case lostSpaceLayout(SpaceID, DisplayID)
  case tilingCompetes
  /// VoiceOver uses the keys of some shortcuts.
  case shortcutsPaused
  case updateWaiting(String)
}

extension Arranger {
  /// The most urgent thing to tell, or nil when nothing is wrong. One that the person has looked into
  /// makes way for the others, as some last until Zonewright starts again.
  public func panelBanner(pausesShortcuts: Bool, waitingUpdate: String?) -> PanelBanner? {
    let banners = panelBanners(pausesShortcuts: pausesShortcuts, waitingUpdate: waitingUpdate)
    // Without access nothing else matters.
    if banners.first == .accessOff { return .accessOff }
    return banners.first { !lookedInto.contains($0) } ?? banners.first
  }

  /// The most urgent first.
  private func panelBanners(pausesShortcuts: Bool, waitingUpdate: String?) -> [PanelBanner] {
    var banners: [PanelBanner] = []
    if access == Access.none { banners.append(.accessOff) }
    if let accessRequest { banners.append(.accessAsked(accessRequest)) }
    banners += library.notices.map(PanelBanner.libraryProblem)
    if let panel, let window = panel.window, access == .chosenApps, !panel.isWindowAllowed {
      banners.append(.windowNotAllowed(window.app))
    }
    let ordered = displays.leftToRight
    banners += ordered.filter { library.hasLostLayout(for: $0.id) }.map { .lostLayout($0.id) }
    banners += ordered.flatMap { display in
      spaces(of: display).filter { library.hasLostLayout(of: $0, on: display.id) }
        .map { .lostSpaceLayout($0, display.id) }
    }
    if !competingTiling.isEmpty { banners.append(.tilingCompetes) }
    if pausesShortcuts { banners.append(.shortcutsPaused) }
    if let waitingUpdate { banners.append(.updateWaiting(waitingUpdate)) }
    return banners
  }
}
