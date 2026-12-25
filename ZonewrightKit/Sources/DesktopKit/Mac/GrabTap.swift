import AppKit
@preconcurrency import ApplicationServices
import Synchronization
import ZoneModel

/// The event tap through which macOS asks what to do with the events of the main pointer button.
///
/// Every such event on the Mac waits for the answer. So this has a thread of its own, decides from
/// what it knows already, and hands on everything else. Should the process end, macOS removes the
/// tap and the next events go straight to their apps.
final class GrabTap: Sendable {
  private static let types: [CGEventType] = [.leftMouseDown, .leftMouseDragged, .leftMouseUp]

  /// Nil once this has stopped.
  private let grab: Mutex<WindowGrab?>
  private let onPress: @Sendable (_ number: Int, _ point: ScreenPoint) -> Void
  private let onNews: @Sendable ([InputEvent]) -> Void
  /// Set once, before the thread starts.
  nonisolated(unsafe) private var port: CFMachPort?
  /// Used only on the thread of the tap.
  nonisolated(unsafe) private var heldPress: CGEvent?

  /// Both closures are called on the thread of the tap and must not wait for anything. `onPress`
  /// asks for the window at a point, to be told through `hear`.
  init(
    with keys: GrabKeys, onPress: @escaping @Sendable (_ number: Int, _ point: ScreenPoint) -> Void,
    onNews: @escaping @Sendable ([InputEvent]) -> Void
  ) {
    grab = Mutex(WindowGrab(with: keys))
    self.onPress = onPress
    self.onNews = onNews
  }

  /// Returns false when macOS does not allow it, which takes access.
  func start() -> Bool {
    let mask = Self.types.reduce(CGEventMask()) { $0 | 1 << $1.rawValue }
    port = CGEvent.tapCreate(
      tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
      eventsOfInterest: mask,
      callback: { proxy, type, event, context in
        guard let context else { return Unmanaged.passUnretained(event) }
        let tap = Unmanaged<GrabTap>.fromOpaque(context).takeUnretainedValue()
        return tap.passesOn(event, of: type, at: proxy) ? Unmanaged.passUnretained(event) : nil
      }, userInfo: Unmanaged.passUnretained(self).toOpaque())
    guard port != nil else { return false }
    // The thread keeps this alive for as long as macOS may call it.
    let thread = Thread { self.run() }
    thread.name = "zonewright.grab"
    thread.qualityOfService = .userInteractive
    thread.start()
    return true
  }

  private func run() {
    guard let port, let source = CFMachPortCreateRunLoopSource(nil, port, 0) else { return }
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .defaultMode)
    // Taking the tap away may not wake this, and until it wakes only its memory is in use.
    let longestSleep = 60.0
    while CFMachPortIsValid(port) {
      CFRunLoopRunInMode(.defaultMode, longestSleep, false)
    }
  }

  /// Returns what there is still to tell. A press held back just then is lost, as by now its release
  /// may have gone to the app, which must not be left with a button that seems to stay down.
  func stop() -> [InputEvent] {
    let news = grab.withLock { grab in
      defer { grab = nil }
      return grab?.missRelease().news ?? []
    }
    if let port {
      CGEvent.tapEnable(tap: port, enable: false)
      CFMachPortInvalidate(port)
    }
    return news
  }

  var isOn: Bool { port.map(CGEvent.tapIsEnabled) ?? false }

  func hear(window: WindowID?, under press: Int) {
    grab.withLock { $0?.hear(window: window, under: press) }
  }

  /// Ends a drag whose release never came. Returns what there is to tell of it.
  func missReleaseOfDrag() -> [InputEvent] {
    grab.withLock { grab in
      grab?.isDragging == true ? grab?.missRelease().news ?? [] : []
    }
  }

  // MARK: On the thread of the tap

  private func passesOn(
    _ event: CGEvent, of type: CGEventType, at proxy: CGEventTapProxy
  ) -> Bool {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
      switchBackOn(at: proxy)
      return true
    }
    guard let input = InputEvent(event, of: type) else { return true }
    let (decided, press) = grab.withLock { ($0?.decide(on: input), $0?.heldPress) }
    guard let decided else { return true }
    carryOut(decided, at: proxy)
    if type == .leftMouseDown, let press {
      heldPress = event.copy()
      onPress(press, ScreenPoint(event.location))
    }
    return decided.isPassedOn
  }

  /// macOS stops asking when an answer took too long, and lets the events through meanwhile. Without
  /// access the tap must stay off, as every event would then wait for an answer that never counts.
  private func switchBackOn(at proxy: CGEventTapProxy) {
    let isAllowed = AXIsProcessTrusted()
    let missed: WindowGrab.Decision? = grab.withLock { grab in
      guard grab != nil else { return nil }
      if isAllowed, let port { CGEvent.tapEnable(tap: port, enable: true) }
      return isAllowed && Self.isButtonDown ? nil : grab?.missRelease()
    }
    if let missed { carryOut(missed, at: proxy) }
    Log.desktop.notice("The event tap was off. Allowed again: \(isAllowed, privacy: .public)")
  }

  /// What is posted at the proxy goes on from behind the tap, so the tap does not see it again.
  private func carryOut(_ decision: WindowGrab.Decision, at proxy: CGEventTapProxy) {
    for event in decision.playedBack {
      switch event {
      case .pointerDown: heldPress?.tapPostEvent(proxy)
      case .pointerUp:
        let release = heldPress?.copy()
        release?.type = .leftMouseUp
        release?.tapPostEvent(proxy)
      case .pointerDragged, .dragCancelled, .windowGrabbed: break
      }
    }
    if decision.isPassedOn { heldPress = nil }
    if !decision.news.isEmpty { onNews(decision.news) }
  }

  /// Whether a finger holds the button, whatever apps were told.
  static var isButtonDown: Bool { CGEventSource.buttonState(.hidSystemState, button: .left) }
}

extension InputEvent {
  fileprivate init?(_ event: CGEvent, of type: CGEventType) {
    let point = ScreenPoint(event.location)
    let keys = ModifierKeys(NSEvent.ModifierFlags(rawValue: UInt(event.flags.rawValue)))
    switch type {
    case .leftMouseDown: self = .pointerDown(at: point, holding: keys)
    case .leftMouseDragged: self = .pointerDragged(to: point, holding: keys)
    case .leftMouseUp: self = .pointerUp(at: point, holding: keys)
    default: return nil
    }
  }
}
