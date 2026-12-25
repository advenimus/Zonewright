import DesktopKit
import ZoneModel

extension Arranger {
  /// Brings windows that are off every display, or mostly so, onto the nearest one, and shows those
  /// of them that are hidden or minimized.
  func gatherStrays() async -> Outcome {
    guard await desktop.access() != .none else { return .needsAccess([]) }
    let listed = await desktop.windows(of: await desktop.appsWithWindows())
    let snapshot = await plannedSnapshot()
    let shown = Dictionary(
      snapshot.windows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    let areas = snapshot.displays.map(spacedArea)
    // Apps without a bundle identifier are not among those listed.
    let windows =
      listed.windows.map { shown[$0.id] ?? $0 } + snapshot.windows.filter { $0.app == nil }

    var denied: Set<AppID> = []
    var results: [(window: WindowID, result: PlacementResult)] = []
    var moves: [Placement] = []
    for window in windows {
      guard let frame = window.frame.broughtBack(into: areas) else { continue }
      if let app = window.app, listed.denied.contains(app) {
        denied.insert(app)
      } else if shown[window.id] == nil, let failure = await reveal(window.id) {
        results.append((window.id, failure))
      } else {
        moves.append(
          Placement(window: window.id, frame: frame, margin: snapSettings.spacing.margin))
      }
    }
    // Off screen is no place to go back to, so no earlier frame is kept.
    let moved = await move(moves, for: .restoring)
    results += zip(moves, moved).map { ($0.window, $1) }
    return outcome(of: results, denied: denied)
  }
}
