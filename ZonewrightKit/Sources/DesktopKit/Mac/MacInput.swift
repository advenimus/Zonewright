import AppKit
import Carbon.HIToolbox
import ZoneModel

/// Listens to the main pointer button in other apps, for as long as someone reads the events.
///
/// macOS delivers copies of these events without access. Only keys other than modifiers need it, so
/// without access Escape is not heard.
@MainActor
final class MacInput {
  private var feed: InputFeed?
  private var pointerMonitor: Any?
  private var escapeMonitor: Any?
  private var grab: MacGrab?
  /// Where the pointer was last seen with the button down, or nil while it is up.
  private var pressedPointer: ScreenPoint?

  static func events() -> InputEvents {
    let input = MacInput()
    // The monitors keep `input` alive until they are removed here.
    let (events, feed) = InputEvents.make(
      onEnd: { Task { @MainActor in input.stop() } },
      onListenForEscape: { isOn in
        if isOn { input.listenForEscape() } else { input.stopListeningForEscape() }
      },
      onGrabWindows: { input.grabWindows(with: $0, except: $1) })
    input.start(feeding: feed)
    return events
  }

  private func start(feeding feed: InputFeed) {
    self.feed = feed
    let mask: NSEvent.EventTypeMask = [
      .leftMouseDown, .leftMouseDragged, .leftMouseUp, .flagsChanged,
    ]
    pointerMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { event in
      MainActor.assumeIsolated { self.heard(event) }
    }
    if pointerMonitor == nil { Log.desktop.error("macOS does not let drags be watched.") }
  }

  private func stop() {
    grab?.stop()
    grab = nil
    feed = nil
    pressedPointer = nil
    stopListeningForEscape()
    if let pointerMonitor { NSEvent.removeMonitor(pointerMonitor) }
    pointerMonitor = nil
  }

  private func heard(_ event: NSEvent) {
    let keys = ModifierKeys(event.modifierFlags)
    switch event.type {
    case .leftMouseDown:
      guard let point = event.screenPoint else { return }
      pressedPointer = point
      feed?.send(.pointerDown(at: point, holding: keys))
    case .leftMouseDragged, .flagsChanged:
      guard let last = pressedPointer else { return }
      let point = event.type == .flagsChanged ? last : event.screenPoint ?? last
      pressedPointer = point
      feed?.send(.pointerDragged(to: point, holding: keys))
    case .leftMouseUp:
      guard let last = pressedPointer else { return }
      pressedPointer = nil
      stopListeningForEscape()
      feed?.send(.pointerUp(at: event.screenPoint ?? last, holding: keys))
    default: break
    }
  }

  private func grabWindows(with keys: GrabKeys?, except apps: Set<AppID>) {
    if let grab, grab.isOn, grab.keys == keys {
      grab.leftAlone = apps
      return
    }
    grab?.stop()
    grab = keys.flatMap { keys in MacGrab(with: keys) { [weak self] in self?.grabHeard($0) } }
    grab?.leftAlone = apps
    if keys != nil, grab == nil {
      Log.desktop.error("macOS does not let windows be dragged by any part.")
    }
  }

  /// macOS tells the monitor nothing of presses that were held back, only of keys pressed meanwhile.
  private func grabHeard(_ news: [InputEvent]) {
    for event in news {
      switch event {
      case .windowGrabbed(_, let point, _), .pointerDragged(let point, _): pressedPointer = point
      case .pointerUp:
        pressedPointer = nil
        stopListeningForEscape()
      case .pointerDown, .dragCancelled: break
      }
      feed?.send(event)
    }
  }

  /// The one place where macOS hands Zonewright the keys a person types in other apps. It keeps none
  /// and looks only for Escape, and it runs only while the button is down and a reader asks for it.
  private func listenForEscape() {
    guard escapeMonitor == nil, pressedPointer != nil else { return }
    escapeMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
      guard Int(event.keyCode) == kVK_Escape else { return }
      MainActor.assumeIsolated { self.feed?.send(.dragCancelled) }
    }
  }

  private func stopListeningForEscape() {
    if let escapeMonitor { NSEvent.removeMonitor(escapeMonitor) }
    escapeMonitor = nil
  }
}

extension NSEvent {
  /// Where a pointer event took place. Core Graphics measures downward from the top of the primary
  /// display, as `ScreenPoint` does.
  public var screenPoint: ScreenPoint? {
    cgEvent.map { ScreenPoint($0.location) }
  }
}

extension ScreenPoint {
  init(_ location: CGPoint) {
    self.init(x: location.x, y: location.y)
  }
}

extension ModifierKeys {
  public init(_ flags: NSEvent.ModifierFlags) {
    let pairs: [(NSEvent.ModifierFlags, ModifierKeys)] = [
      (.shift, .shift), (.control, .control), (.option, .option), (.command, .command),
      (.function, .function),
    ]
    self = pairs.reduce(into: []) { keys, pair in
      if flags.contains(pair.0) { keys.insert(pair.1) }
    }
  }
}
