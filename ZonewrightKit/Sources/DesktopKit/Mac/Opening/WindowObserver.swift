@preconcurrency import ApplicationServices

/// Hears from one app each time it makes a window, from `start` until `stop`.
///
/// Apps also tell of windows they only bring back, and of dialogs and tabs, some before they list the
/// window. So this only says that there is news, and whoever hears it has to look.
final class WindowObserver: Sendable {
  /// Called on the main thread.
  private let onWindow: @Sendable () -> Void
  @MainActor private var observer: AXObserver?

  init(onWindow: @escaping @Sendable () -> Void) {
    self.onWindow = onWindow
  }

  struct Registration: Sendable {
    fileprivate let observer: AXObserver
  }

  /// This waits for the app, so call it on the app's queue.
  func register(for app: pid_t) throws(AccessibilityFailure) -> Registration {
    var made: AXObserver?
    let creation = AXObserverCreate(
      app,
      { _, _, _, context in
        guard let context else { return }
        Unmanaged<WindowObserver>.fromOpaque(context).takeUnretainedValue().onWindow()
      }, &made)
    if let failure = AccessibilityFailure(creation) { throw failure }
    guard let made else { throw .unsupported }
    let addition = AXObserverAddNotification(
      made, AXUIElementCreateApplication(app), kAXWindowCreatedNotification as CFString,
      Unmanaged.passUnretained(self).toOpaque())
    if let failure = AccessibilityFailure(addition) { throw failure }
    return Registration(observer: made)
  }

  @MainActor
  func start(_ registration: Registration) {
    observer = registration.observer
    let source = AXObserverGetRunLoopSource(registration.observer)
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
  }

  @MainActor
  func stop() {
    guard let observer else { return }
    CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
    self.observer = nil
  }
}
