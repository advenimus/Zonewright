import Synchronization
import ZoneModel

/// Knows which placement of a window is the latest one, as a later one takes over from an earlier one
/// that has yet to settle.
///
/// It also holds on to the window's element meanwhile. Without identifiers, a window can only be
/// found by its frame, and the frame of a window on its way is no help.
final class LatestPlacements: Sendable {
  private struct Entry {
    let number: Int
    var element: AccessibilityElement?
  }

  private struct State {
    var lastNumber = 0
    var entries: [WindowID: Entry] = [:]
  }

  private let state = Mutex(State())

  /// Takes over from any earlier placement of the window. Returns what tells this one from others.
  func begin(_ window: WindowID) -> Int {
    state.withLock { state in
      state.lastNumber += 1
      state.entries[window] = Entry(
        number: state.lastNumber, element: state.entries[window]?.element)
      return state.lastNumber
    }
  }

  func end(_ number: Int, of window: WindowID) {
    state.withLock { state in
      if state.entries[window]?.number == number { state.entries[window] = nil }
    }
  }

  func isLatest(_ number: Int, of window: WindowID) -> Bool {
    state.withLock { $0.entries[window]?.number == number }
  }

  func keep(_ element: AccessibilityElement, for window: WindowID) {
    state.withLock { $0.entries[window]?.element = element }
  }

  /// Nil when the window is not on its way.
  func element(of window: WindowID) -> AccessibilityElement? {
    state.withLock { $0.entries[window]?.element }
  }

  /// Nil when it is not the element of a window on its way.
  func window(of element: AccessibilityElement) -> WindowID? {
    state.withLock { $0.entries.first { $0.value.element == element }?.key }
  }
}
