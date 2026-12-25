import AppKit
import DesktopContract

/// How long the late windows take, in seconds.
private let lateness = 0.1

// AppKit passes other apps' requests to a window through `accessibilitySetValue`, on the main
// thread, although it calls that method deprecated. An override marked the same way may call it.

/// Does what other apps ask, but a moment later.
final class LateMovingWindow: NSWindow {
  @available(macOS, deprecated: 10.10)
  override func accessibilitySetValue(
    _ value: Any?, forAttribute attribute: NSAccessibility.Attribute
  ) {
    nonisolated(unsafe) let value = value
    DispatchQueue.main.asyncAfter(deadline: .now() + lateness) {
      super.accessibilitySetValue(value, forAttribute: attribute)
    }
  }
}

/// Takes any size other apps ask for, then grows back to its minimum size a moment later.
final class LateCorrectingWindow: NSWindow {
  @available(macOS, deprecated: 10.10)
  override func accessibilitySetValue(
    _ value: Any?, forAttribute attribute: NSAccessibility.Attribute
  ) {
    super.accessibilitySetValue(value, forAttribute: attribute)
    guard attribute == .size else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + lateness) {
      MainActor.assumeIsolated { self.growToMinimum() }
    }
  }

  private func growToMinimum() {
    let size = NSSize(
      width: max(frame.width, FixtureSize.minimum.width),
      height: max(frame.height, FixtureSize.minimum.height))
    guard size != frame.size else { return }
    // AppKit measures from the bottom, and a window grows down from its title bar.
    let origin = NSPoint(x: frame.minX, y: frame.maxY - size.height)
    setFrame(NSRect(origin: origin, size: size), display: true)
  }
}
