import DesktopKit
import ZoneModel

/// Windows dragged by any part, which Zonewright moves itself.
extension Arranger {
  /// The keys for zones may be down from the start, as in any other drag.
  func letGrabWindows() {
    dragging.input?.grabWindows(
      with: dragChord.map {
        GrabKeys(chord: $0.keys, others: dragKeys.snap.union(dragKeys.span))
      }, except: library.ignoredApps)
  }

  /// The app never hears of the press that grabbed its window, so the window would stay behind others.
  /// Its app may be slow, and the drag goes on meanwhile. What stands in the way, such as missing
  /// access, also stops the first move, which tells of it.
  func bringForward(_ window: WindowID) {
    Task { [desktop] in _ = await desktop.focus(window) }
  }

  /// Has the window follow the pointer, unless a command is moving it just then.
  func carryGrabbedWindow() {
    guard let drag, let origin = drag.grabbedOrigin, !isUnderWay(drag.window) else { return }
    let window = drag.window
    if dragging.carries[window] != nil {
      dragging.carries[window]?.next = origin
    } else {
      dragging.carries[window] = WindowCarry(next: origin, task: Task { await carry(window) })
    }
  }

  private func carry(_ window: WindowID) async {
    while let origin = dragging.carries[window]?.next, !isUnderWay(window) {
      dragging.carries[window]?.next = nil
      switch await desktop.moveHeld(window, to: origin) {
      // An app that hangs may answer again, and is asked for the next move.
      case .placed, .adjusted, .superseded, .refused: break
      case .gone: endGrab(of: window)
      case .needsAccess(let app):
        endGrab(of: window)
        _ = askForAccess(to: app, of: window)
      }
    }
    dragging.carries[window] = nil
  }

  private func endGrab(of window: WindowID) {
    dragging.carries[window]?.next = nil
    if drag?.window == window { endDrag() }
  }
}
