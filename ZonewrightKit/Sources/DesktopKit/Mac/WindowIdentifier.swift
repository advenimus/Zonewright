import ApplicationServices
import ZoneModel

/// How a window of the accessibility API is matched to one of the window server.
public enum WindowMatching: Sendable {
  /// Asks a private macOS function, and matches by owner and frame if it is missing.
  case byIdentifier
  case byOwnerAndFrame
}

struct WindowIdentifier: Sendable {
  private typealias Function =
    @convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError

  private let function: Function?

  init(_ matching: WindowMatching) {
    switch matching {
    case .byIdentifier: function = Self.lookUpFunction()
    case .byOwnerAndFrame: function = nil
    }
  }

  /// `candidates` are the windows of the app the element belongs to.
  func id(
    of window: AccessibilityElement, among candidates: [ServerWindow]
  ) throws(AccessibilityFailure) -> WindowID? {
    guard let function else {
      let frame = try window.frame()
      let matches = candidates.filter { $0.frame.matches(frame) }
      guard matches.count <= 1 else { throw .ambiguous }
      return matches.first?.id
    }
    var id = CGWindowID()
    if let failure = AccessibilityFailure(function(window.element, &id)) { throw failure }
    return WindowID(rawValue: id)
  }

  /// The window as the accessibility API knows it, or nil when its app does not list it.
  func element(for window: ServerWindow) throws(AccessibilityFailure) -> AccessibilityElement? {
    let matchesByFrame = function == nil
    if matchesByFrame, window.sharesFrame { throw .ambiguous }
    var found: AccessibilityElement?
    for element in try AccessibilityElement(app: window.owner).windows() {
      do {
        guard try id(of: element, among: [window]) == window.id else { continue }
      } catch .unsupported {
        // Some apps list things that are not windows. The one looked for may come later.
        continue
      }
      if !matchesByFrame { return element }
      guard found == nil else { throw .ambiguous }
      found = element
    }
    return found
  }

  private static func lookUpFunction() -> Function? {
    let anyLoadedLibrary = UnsafeMutableRawPointer(bitPattern: -2)
    guard let symbol = dlsym(anyLoadedLibrary, "_AXUIElementGetWindow") else {
      Log.desktop.notice("The window id function is missing. Windows are matched by frame.")
      return nil
    }
    return unsafeBitCast(symbol, to: Function.self)
  }
}
