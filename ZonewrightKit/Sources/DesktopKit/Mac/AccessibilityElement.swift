@preconcurrency import ApplicationServices
import ZoneModel

enum AccessibilityFailure: Error {
  /// The person has not allowed Zonewright to control this app.
  case notAllowed
  case notResponding
  /// The window or app is no longer there.
  case gone
  case unsupported
  /// Windows can only be told apart by frame, and several have the same one.
  case ambiguous

  init?(_ error: AXError) {
    switch error {
    case .success: return nil
    case .apiDisabled: self = .notAllowed
    case .cannotComplete: self = .notResponding
    case .invalidUIElement: self = .gone
    default: self = .unsupported
    }
  }
}

/// An app or window reached through the accessibility API. Every call waits for the other app, so
/// use it only on that app's queue.
struct AccessibilityElement: Equatable, Sendable {
  let element: AXUIElement

  init(_ element: AXUIElement) {
    self.element = element
  }

  init(app: pid_t) {
    element = AXUIElementCreateApplication(app)
  }

  /// Limits how long any call made by this process waits for an app that hangs.
  static func limitWaiting(to seconds: Float) {
    let error = AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), seconds)
    if error != .success {
      Log.desktop.error("Could not set the accessibility timeout, error \(error.rawValue).")
    }
  }

  func windows() throws(AccessibilityFailure) -> [AccessibilityElement] {
    try elements(of: kAXWindowsAttribute)
  }

  /// The other elements that an attribute of this one lists.
  func elements(of attribute: String) throws(AccessibilityFailure) -> [AccessibilityElement] {
    (try value(of: attribute) as? [AXUIElement] ?? []).map(AccessibilityElement.init)
  }

  func focusedWindow() throws(AccessibilityFailure) -> AccessibilityElement {
    try element(of: kAXFocusedWindowAttribute)
  }

  /// Another element that an attribute of this one names.
  func element(of attribute: String) throws(AccessibilityFailure) -> AccessibilityElement {
    let value = try value(of: attribute)
    guard CFGetTypeID(value) == AXUIElementGetTypeID() else { throw .unsupported }
    return AccessibilityElement(unsafeDowncast(value, to: AXUIElement.self))
  }

  /// What an app has at a point on the screen.
  func element(at point: ScreenPoint) throws(AccessibilityFailure) -> AccessibilityElement {
    var found: AXUIElement?
    try check(AXUIElementCopyElementAtPosition(element, Float(point.x), Float(point.y), &found))
    guard let found else { throw .unsupported }
    return AccessibilityElement(found)
  }

  func role() throws(AccessibilityFailure) -> String {
    try text(kAXRoleAttribute)
  }

  func text(_ attribute: String) throws(AccessibilityFailure) -> String {
    guard let text = try value(of: attribute) as? String else { throw .unsupported }
    return text
  }

  func frame() throws(AccessibilityFailure) -> ScreenRect {
    var origin = CGPoint.zero
    var size = CGSize.zero
    guard AXValueGetValue(try structure(of: kAXPositionAttribute), .cgPoint, &origin),
      AXValueGetValue(try structure(of: kAXSizeAttribute), .cgSize, &size)
    else { throw .unsupported }
    do {
      return try ScreenRect(CGRect(origin: origin, size: size))
    } catch {
      throw .unsupported
    }
  }

  func move(to point: ScreenPoint) throws(AccessibilityFailure) {
    var origin = CGPoint(x: point.x, y: point.y)
    guard let value = AXValueCreate(.cgPoint, &origin) else { throw .unsupported }
    try set(kAXPositionAttribute, to: value)
  }

  func resize(to frame: ScreenRect) throws(AccessibilityFailure) {
    var size = CGSize(width: frame.width, height: frame.height)
    guard let value = AXValueCreate(.cgSize, &size) else { throw .unsupported }
    try set(kAXSizeAttribute, to: value)
  }

  func flag(_ attribute: String) throws(AccessibilityFailure) -> Bool {
    try value(of: attribute) as? Bool ?? false
  }

  func set(_ attribute: String, to value: CFTypeRef) throws(AccessibilityFailure) {
    try check(AXUIElementSetAttributeValue(element, attribute as CFString, value))
  }

  func perform(_ action: String) throws(AccessibilityFailure) {
    try check(AXUIElementPerformAction(element, action as CFString))
  }

  private func structure(of attribute: String) throws(AccessibilityFailure) -> AXValue {
    let value = try value(of: attribute)
    guard CFGetTypeID(value) == AXValueGetTypeID() else { throw .unsupported }
    return unsafeDowncast(value, to: AXValue.self)
  }

  private func value(of attribute: String) throws(AccessibilityFailure) -> CFTypeRef {
    var value: CFTypeRef?
    try check(AXUIElementCopyAttributeValue(element, attribute as CFString, &value))
    guard let value else { throw .unsupported }
    return value
  }

  private func check(_ error: AXError) throws(AccessibilityFailure) {
    if let failure = AccessibilityFailure(error) { throw failure }
  }
}
