import DesktopKit
import Library
import ZoneModel

/// Which open window stands for each window of a scene. The windows of an app are matched in the
/// order they were opened, which their ids follow.
struct SceneMatch: Equatable {
  let windows: [SceneWindow]
  /// By place in `windows`.
  private var found: [Int: WindowID] = [:]

  init(_ windows: [SceneWindow]) {
    self.windows = windows
  }

  /// Whether every window the scene has for these apps has an open one.
  func isComplete(for apps: Set<AppID>) -> Bool {
    windows.indices.allSatisfy { !apps.contains(windows[$0].app) || found[$0] != nil }
  }

  /// Gives each window the scene has for these apps, and that has none yet, one of those open, and
  /// returns those it has just given. A window that is no longer open makes way.
  mutating func take(_ open: [Window], of apps: Set<AppID>) -> [(SceneWindow, Window)] {
    let stillOpen = Set(open.map(\.id))
    found = found.filter { !apps.contains(windows[$0.key].app) || stillOpen.contains($0.value) }
    var taken = Set(found.values)
    var matched: [(SceneWindow, Window)] = []
    for (place, saved) in windows.enumerated() where found[place] == nil && apps.contains(saved.app)
    {
      let next =
        open.filter { $0.app == saved.app && !taken.contains($0.id) }
        .min { $0.id.rawValue < $1.id.rawValue }
      guard let next else { continue }
      found[place] = next.id
      taken.insert(next.id)
      matched.append((saved, next))
    }
    return matched
  }
}
