import ZoneModel

/// Where a window that moves late will be in the end.
struct Landing {
  let frame: ScreenRect
  /// How often the window's frame is read before it lands, once no placement waits for that any more.
  /// Until then it lands when the placement is confirmed.
  var readsLeft: Int?
}
