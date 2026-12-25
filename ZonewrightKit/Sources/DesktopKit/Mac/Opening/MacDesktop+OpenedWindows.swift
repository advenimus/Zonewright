import AppKit
import ZoneModel

/// What a window that an app lists, and did not have before, turns out to be.
enum FoundWindow: Sendable {
  case opened(ServerWindow)
  /// It took the place of another window, but no tab bar shows that they are tabs.
  case maybeTab(ServerWindow)
  /// It is not on screen yet, or its app has yet to say that it is a standard one.
  case undecided(WindowID)
  case tab(WindowID)

  var id: WindowID {
    switch self {
    case .opened(let window), .maybeTab(let window): window.id
    case .undecided(let id), .tab(let id): id
    }
  }
}

extension MacDesktop {
  public var openedWindows: AsyncStream<OpenedWindow> {
    AsyncStream { continuation in
      // Read here, not in a task that starts later, so that a window opened in between counts.
      let windowsBefore = ServerWindow.all()
      let watching = Task { @MainActor in
        await WindowOpenings(on: self, besides: windowsBefore) { continuation.yield($0) }.watch()
      }
      continuation.onTermination = { _ in watching.cancel() }
    }
  }

  /// Waits for the app, so call it on the app's queue. `known` are the windows it had before.
  func newWindows(
    of app: pid_t, besides known: Set<WindowID>
  ) throws(AccessibilityFailure) -> [FoundWindow] {
    let windows = ServerWindow.all(of: app)
    let shown = windows.filter(\.isOnScreen)
    var found: [FoundWindow] = []
    for element in try AccessibilityElement(app: app).windows() {
      do throws(AccessibilityFailure) {
        guard let id = try windowID(of: element, among: shown), !known.contains(id) else {
          continue
        }
        found.append(try look(at: element, id, among: windows, besides: known))
      } catch .unsupported, .ambiguous, .gone {
        continue
      }
    }
    // Apps list their front window first, while macOS numbers windows as they are made.
    return found.sorted { $0.id.rawValue < $1.id.rawValue }
  }

  private func look(
    at element: AccessibilityElement, _ id: WindowID, among windows: [ServerWindow],
    besides known: Set<WindowID>
  ) throws(AccessibilityFailure) -> FoundWindow {
    guard let window = windows.first(where: { $0.id == id }), window.isOnScreen,
      try element.isStandardWindow()
    else { return .undecided(id) }
    guard window.tookPlace(ofOneOf: windows.filter { known.contains($0.id) }) else {
      return .opened(window)
    }
    return try element.hasTabBar() ? .tab(id) : .maybeTab(window)
  }
}

extension AccessibilityElement {
  /// Not a sheet, dialog, palette or panel, nor in the way of the rest of its app.
  fileprivate func isStandardWindow() throws(AccessibilityFailure) -> Bool {
    guard try role() == kAXWindowRole, try text(kAXSubroleAttribute) == kAXStandardWindowSubrole
    else { return false }
    do {
      return try !flag(kAXModalAttribute)
    } catch .unsupported {
      return true
    }
  }

  fileprivate func hasTabBar() throws(AccessibilityFailure) -> Bool {
    for child in try elements(of: kAXChildrenAttribute) where try child.role() == kAXTabGroupRole {
      return true
    }
    return false
  }
}

extension ServerWindow {
  /// A tab bar that appears may push the lower edge of its window down.
  private static let tallestTabBar = 60.0

  /// Whether it is where one of these was that is off screen now. To macOS each tab of a window is a
  /// window too, and one that opens takes the place of another.
  fileprivate func tookPlace(ofOneOf others: [ServerWindow]) -> Bool {
    others.contains { other in
      !other.isOnScreen && other.frame.hasOrigin(of: frame) && other.frame.width == frame.width
        && abs(other.frame.height - frame.height) <= Self.tallestTabBar
    }
  }
}
