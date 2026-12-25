import ZoneModel

/// Where a command asked a window to go.
///
/// Zones are kept by their ids, as the person may edit them or choose another layout while the window
/// stays where it is.
struct AskedPlace {
  let frame: ScreenRect
  /// Empty for a place that is not made up of zones.
  var zones: [ZoneID] = []

  /// Where that is now, or nil when its zones are not in the layout in use.
  func frame(in area: ZonedArea) -> ScreenRect? {
    zones.isEmpty ? frame : area.frame(around: zones)
  }
}
