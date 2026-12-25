import AppKit
import ZoneModel

/// Listens to the pointer over other apps' windows, for as long as someone reads.
@MainActor
enum MacPointerMoves {
  static func stream() -> AsyncStream<ScreenPoint> {
    AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
      let hear: @MainActor (ScreenPoint) -> Void = { point in
        if !isOverOwnWindow(point) { continuation.yield(point) }
      }
      if let tap = PointerTap(onMove: hear) {
        continuation.onTermination = { _ in Task { @MainActor in tap.stop() } }
        return
      }
      Log.desktop.notice("The pointer is watched by a monitor, as a tap is not allowed.")
      nonisolated(unsafe) let monitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) {
        event in
        MainActor.assumeIsolated { if let point = event.screenPoint { hear(point) } }
      }
      if monitor == nil { Log.desktop.error("macOS does not let the pointer be watched.") }
      continuation.onTermination = { _ in
        // It is only ever handed back here.
        Task { @MainActor in monitor.map(NSEvent.removeMonitor) }
      }
    }
  }

  /// macOS is asked what is in front only where one of these windows can be.
  private static func isOverOwnWindow(_ point: ScreenPoint) -> Bool {
    guard let place = NSPoint(point) else { return false }
    let mayBe = NSApplication.shared.windows.contains {
      $0.isVisible && !$0.ignoresMouseEvents && $0.frame.contains(place)
    }
    guard mayBe else { return false }
    let front = NSWindow.windowNumber(at: place, belowWindowWithWindowNumber: 0)
    return NSApplication.shared.window(withWindowNumber: front) != nil
  }
}

/// Hears each move of the pointer without taking it from anyone.
///
/// A global monitor does take it: while another app is active, macOS gives a move over a window of
/// this app to the monitor or to the window, not to both. The panel then lost most of them, and with
/// them what the pointer was on.
@MainActor
private final class PointerTap {
  private let onMove: (ScreenPoint) -> Void
  private var port: CFMachPort?

  /// Nil when it is not allowed. This looks first, as asking for a tap could make macOS ask the
  /// person.
  init?(onMove: @escaping @MainActor (ScreenPoint) -> Void) {
    guard CGPreflightListenEventAccess() else { return nil }
    self.onMove = onMove
    port = CGEvent.tapCreate(
      tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
      eventsOfInterest: 1 << CGEventType.mouseMoved.rawValue,
      callback: { _, type, event, context in
        let point = ScreenPoint(event.location)
        if let context {
          // The tap is on the main run loop, and `stop` takes it away before this object goes.
          MainActor.assumeIsolated {
            Unmanaged<PointerTap>.fromOpaque(context).takeUnretainedValue().heard(type, at: point)
          }
        }
        return Unmanaged.passUnretained(event)
      }, userInfo: Unmanaged.passUnretained(self).toOpaque())
    guard let port, let source = CFMachPortCreateRunLoopSource(nil, port, 0) else { return nil }
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
  }

  func stop() {
    if let port { CFMachPortInvalidate(port) }
    port = nil
  }

  private func heard(_ type: CGEventType, at point: ScreenPoint) {
    if type == .mouseMoved {
      onMove(point)
    } else if let port {
      // macOS turns a tap off when an answer took too long.
      CGEvent.tapEnable(tap: port, enable: true)
    }
  }
}
