import DesktopKit
import Library
import ZoneModel

/// A scene as a picture of one display: a zone for each place it has windows, with the apps there.
public struct SceneMap: Identifiable, Sendable {
  public let id: DisplayID
  /// Width over height of the area the windows were saved in.
  public let shape: Double
  public let isConnected: Bool
  public let zones: [Zone]
  public let apps: [ZoneID: [AppID]]

  /// Windows that differ by less than this in each side are in the same place.
  private static let samePlace = 0.02

  /// Connected displays first, left to right, then the others.
  public static func maps(of scene: SavedScene, on displays: [Display]) -> [SceneMap] {
    let connected = displays.sorted { ($0.bounds.x, $0.bounds.y) < ($1.bounds.x, $1.bounds.y) }
      .map(\.id)
    let saved = Set(scene.windows.map(\.display))
    let others = saved.subtracting(connected).sorted { $0.rawValue < $1.rawValue }
    return (connected.filter(saved.contains) + others).compactMap { display in
      map(
        of: scene.windows.filter { $0.display == display }, on: display,
        isConnected: connected.contains(display))
    }
  }

  private static func map(
    of windows: [SceneWindow], on display: DisplayID, isConnected: Bool
  ) -> SceneMap? {
    guard let area = windows.first?.usableArea else { return nil }
    var zones: [Zone] = []
    var apps: [ZoneID: [AppID]] = [:]
    for window in windows {
      let zone = zones.first { isSamePlace($0.bounds, window.relative) }
      let id = zone?.id ?? ZoneID()
      if zone == nil { zones.append(Zone(id: id, bounds: window.relative)) }
      if apps[id]?.contains(window.app) != true { apps[id, default: []].append(window.app) }
    }
    return SceneMap(
      id: display, shape: area.width / area.height, isConnected: isConnected, zones: zones,
      apps: apps)
  }

  private static func isSamePlace(_ one: FractionalRect, _ other: FractionalRect) -> Bool {
    [one.x - other.x, one.y - other.y, one.width - other.width, one.height - other.height]
      .allSatisfy { abs($0) < samePlace }
  }
}
