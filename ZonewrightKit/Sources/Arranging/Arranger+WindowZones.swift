import DesktopKit
import ZoneModel

extension Arranger {
  /// Zones where the windows on a display are now, to make a layout from. It needs no access.
  public func zonesFromWindows(
    on displayID: DisplayID
  ) async throws(WindowZonesError) -> [Zone] {
    let snapshot = await desktop.snapshot()
    guard let display = snapshot.displays.first(where: { $0.id == displayID }) else {
      throw .noDisplay
    }
    return try spacedArea(of: display).zones(fromWindows: snapshot.windows.map(\.frame))
  }
}
