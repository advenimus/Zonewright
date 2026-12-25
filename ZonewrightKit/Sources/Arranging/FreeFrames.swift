import DesktopKit
import ZoneModel

/// The frames windows had before Zonewright placed them, and the ones it asked them to take.
struct FreeFrames {
  private struct Record {
    let free: ScreenRect
    /// What the last command asked the window to take, before any divider changed it.
    let zone: AskedPlace
    let asked: ScreenRect
    /// Where Zonewright last put the window.
    let placed: ScreenRect
    /// Where it was when it was put there or last pressed.
    var seen: ScreenRect

    init(free: ScreenRect, zone: AskedPlace, asked: ScreenRect, placed: ScreenRect) {
      self.free = free
      self.zone = zone
      self.asked = asked
      self.placed = placed
      seen = placed
    }

    func isStillPlaced(at frame: ScreenRect) -> Bool {
      frame.hasSize(of: seen) && !frame.origin.isMoved(from: seen.origin)
    }

    /// The room the window was given. An app that sizes its windows in steps, as terminals do, leaves
    /// a little of it empty. A window that differs by more has only its own frame.
    var slot: ScreenRect {
      let widestStep = 40.0
      return asked.holds(placed, leavingAtMost: widestStep) ? asked : placed
    }
  }

  private var records: [WindowID: Record] = [:]
  /// Of windows on their way to a new place, which may be anywhere until they have settled.
  private var framesOnTheWay: [WindowID: ScreenRect] = [:]

  var windows: Set<WindowID> { Set(records.keys) }

  /// Nil when the window is free now: never placed, or moved or resized since.
  func freeFrame(of window: Window) -> ScreenRect? {
    record(of: window)?.free ?? framesOnTheWay[window.id]
  }

  /// What the last command asked the window to take, with its zones as they are now. Its app or a
  /// divider may have changed that since. When its zones are not in the layout in use, this is what it
  /// was last asked to take. Nil when the window is free now.
  func zone(of window: Window, in area: ZonedArea) -> ScreenRect? {
    record(of: window).map { $0.zone.frame(in: area) ?? $0.asked }
  }

  /// What the window was last asked to take, by a command or at a divider. Nil when it is free now.
  func room(of window: Window) -> ScreenRect? {
    record(of: window)?.asked
  }

  private func record(of window: Window) -> Record? {
    guard let record = records[window.id], record.isStillPlaced(at: window.frame) else {
      return nil
    }
    return record
  }

  /// `window` is as it was before this placement. `kept` is its free frame when a drag has just taken
  /// it out of its zone.
  mutating func beginPlacing(_ window: Window, keeping kept: ScreenRect?) {
    framesOnTheWay[window.id] = freeFrame(of: window) ?? kept ?? window.frame
  }

  mutating func endPlacing(
    _ window: WindowID, askedFor asked: AskedPlace, at placed: ScreenRect
  ) {
    guard let free = framesOnTheWay.removeValue(forKey: window) else { return }
    records[window] = Record(free: free, zone: asked, asked: asked.frame, placed: placed)
  }

  /// The window went back to where it was, so it is still in the zone it was in, also when a divider
  /// had given it another size there.
  mutating func endPuttingBack(
    _ window: WindowID, askedFor asked: AskedPlace, at placed: ScreenRect
  ) {
    guard let free = framesOnTheWay.removeValue(forKey: window) else { return }
    let before = records[window].flatMap { $0.asked == asked.frame ? $0.zone : nil }
    records[window] = Record(
      free: free, zone: before ?? asked, asked: asked.frame, placed: placed)
  }

  /// A window that kept its size is still in any zone it was asked into before.
  mutating func endResizing(
    _ window: WindowID, askedFor asked: AskedPlace, at placed: ScreenRect
  ) {
    if records[window]?.isStillPlaced(at: placed) == true {
      framesOnTheWay[window] = nil
    } else {
      endPlacing(window, askedFor: asked, at: placed)
    }
  }

  /// The window did not take its new frame. `frame` is where an earlier placement, which was never
  /// confirmed, may have left it, or nil when there was none.
  mutating func abandonPlacing(_ window: WindowID, at frame: ScreenRect?) {
    guard let free = framesOnTheWay.removeValue(forKey: window), let frame,
      records[window]?.isStillPlaced(at: frame) != true, !frame.matches(free)
    else { return }
    records[window] = Record(
      free: free, zone: AskedPlace(frame: frame), asked: frame, placed: frame)
  }

  /// A shaky click shifts a placed window a little. Counting from where it is now keeps many such
  /// clicks from adding up to a move.
  mutating func beginPress(on window: Window) {
    guard record(of: window) != nil else { return }
    records[window.id]?.seen = window.frame
  }

  mutating func forget(_ window: WindowID) {
    records[window] = nil
    framesOnTheWay[window] = nil
  }
}

// MARK: Dividers

extension FreeFrames {
  /// The rooms windows were given when they were last placed, wherever they are now.
  var slots: [WindowID: ScreenRect] { records.mapValues(\.slot) }

  /// The rooms of those of these windows that are still where they were placed.
  func slots(of windows: [Window]) -> [WindowID: ScreenRect] {
    windows.reduce(into: [:]) { $0[$1.id] = record(of: $1)?.slot }
  }

  /// The zone of a window that a divider, or an edit of its layout, has left at another size. Nil when
  /// it has the zone's.
  func zoneToReturnTo(of window: Window, in area: ZonedArea) -> ScreenRect? {
    guard let record = record(of: window), let zone = record.zone.frame(in: area),
      zone != record.asked
    else { return nil }
    return zone
  }

  /// Until `endDividing` these keep their free frames, wherever a divider has them just then.
  mutating func beginDividing(_ windows: [Window]) {
    for window in windows { framesOnTheWay[window.id] = freeFrame(of: window) }
  }

  mutating func divided(_ window: WindowID, askedFor asked: ScreenRect, at taken: ScreenRect) {
    guard let record = records[window] else { return }
    records[window] = Record(free: record.free, zone: record.zone, asked: asked, placed: taken)
  }

  mutating func endDividing(_ windows: [Window]) {
    for window in windows { framesOnTheWay[window.id] = nil }
  }
}
