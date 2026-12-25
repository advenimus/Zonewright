import AppKit
import Carbon.HIToolbox
import ZoneModel

/// What can be told of the keyboard without reading which keys are typed: the modifier keys, and how
/// long ago anything was pressed. None of it needs access.
enum MacHand {
  private static let pressEvents: [CGEventType] = [
    .keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel,
  ]

  /// Nil while an app has secure input on, as for a password.
  static func state() -> HandState? {
    guard !IsSecureEventInputEnabled(), let location = CGEvent(source: nil)?.location else {
      return nil
    }
    let sinceLastPress = pressEvents.map {
      CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
    }.min()
    return HandState(
      pointer: ScreenPoint(location), keys: ModifierKeys(NSEvent.modifierFlags),
      isButtonDown: NSEvent.pressedMouseButtons != 0,
      timeSinceLastPress: .seconds(sinceLastPress ?? 0))
  }

  @MainActor
  static func modifierKeyChanges() -> AsyncStream<HeldKeys> {
    AsyncStream { continuation in
      nonisolated(unsafe) let others = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) {
        continuation.yield(heldKeys(of: $0))
      }
      // The global monitor hears nothing of what is sent to this app, and a key let go there would
      // still count as held.
      nonisolated(unsafe) let own = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) {
        continuation.yield(heldKeys(of: $0))
        return $0
      }
      if others == nil || own == nil {
        Log.desktop.error("macOS does not let held keys be watched.")
      }
      continuation.onTermination = { _ in
        // They are only ever handed back here.
        Task { @MainActor in
          others.map(NSEvent.removeMonitor)
          own.map(NSEvent.removeMonitor)
        }
      }
    }
  }

  private static func heldKeys(of event: NSEvent) -> HeldKeys {
    let age = max(0, ProcessInfo.processInfo.systemUptime - event.timestamp)
    return HeldKeys(ModifierKeys(event.modifierFlags), since: .now - .seconds(age))
  }
}
