import ApplicationServices
import Synchronization

/// Keeps an attribute that assistive apps set turned off while windows of an app are being placed.
/// Some apps animate or ignore moves while it is on.
///
/// Placements overlap, so the attribute comes back only once the last one of the app is done. Calls
/// for one app must come from its queue.
final class EnhancedInterface: Sendable {
  private static let attribute = "AXEnhancedUserInterface"

  private struct Hold {
    var count: Int
    let wasOn: Bool
  }

  private let holds = Mutex<[pid_t: Hold]>([:])

  /// Each call needs a `release` later.
  func hold(for app: pid_t) {
    let isHeld = holds.withLock { holds in
      holds[app]?.count += 1
      return holds[app] != nil
    }
    guard !isHeld else { return }
    let wasOn = turnOff(for: AccessibilityElement(app: app))
    holds.withLock { $0[app] = Hold(count: 1, wasOn: wasOn) }
  }

  func release(for app: pid_t) {
    let isDue = holds.withLock { holds in
      holds[app]?.count -= 1
      guard let hold = holds[app], hold.count == 0 else { return false }
      holds[app] = nil
      return hold.wasOn
    }
    if isDue { turnOn(for: AccessibilityElement(app: app)) }
  }

  /// Returns whether it was on and is now off.
  private func turnOff(for app: AccessibilityElement) -> Bool {
    guard (try? app.flag(Self.attribute)) == true else { return false }
    do {
      try app.set(Self.attribute, to: kCFBooleanFalse)
      return true
    } catch {
      Log.desktop.notice(
        "Could not turn off the enhanced user interface of an app: \(String(describing: error), privacy: .public)"
      )
      return false
    }
  }

  private func turnOn(for app: AccessibilityElement) {
    do {
      try app.set(Self.attribute, to: kCFBooleanTrue)
    } catch {
      Log.desktop.error(
        "Could not turn the enhanced user interface back on: \(String(describing: error), privacy: .public)"
      )
    }
  }
}
