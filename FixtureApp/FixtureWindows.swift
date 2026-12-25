import AppKit
import DesktopContract

@MainActor
final class FixtureWindows {
  private var windows: [FixtureWindow: NSWindow] = [:]
  private var panels: [NSPanel] = []
  private var extras: [NSWindow] = []

  /// Returns the window server's number for each window, as JSON.
  func reopen() -> String {
    NSApplication.shared.unhideWithoutActivation()
    for extra in extras {
      extra.sheetParent?.endSheet(extra)
      extra.close()
    }
    extras = []
    for window in windows.values { window.close() }
    windows = [:]
    for panel in panels { panel.close() }
    panels = []
    for (index, kind) in FixtureWindow.allCases.enumerated() {
      windows[kind] = make(kind, offset: 80 + 30 * Double(index))
    }
    let numbers = windows.map { ($0.key.rawValue, $0.value.windowNumber) }
    let list = Dictionary(uniqueKeysWithValues: numbers)
    guard let json = try? JSONEncoder().encode(list) else { return "could not list the windows" }
    return String(decoding: json, as: UTF8.self)
  }

  /// Returns the window server's number for the window.
  func open(_ kind: ExtraWindow) -> String {
    guard let normal = windows[.normal] else { return "the normal window is not open" }
    let extra = make(.normal, offset: 260 + 30 * Double(extras.count))
    extras.append(extra)
    switch kind {
    case .standard: break
    case .dialog: extra.setAccessibilitySubrole(.dialog)
    case .sheet:
      extra.orderOut(nil)
      normal.beginSheet(extra)
    case .tab:
      extra.orderOut(nil)
      normal.addTabbedWindow(extra, ordered: .above)
      extra.makeKeyAndOrderFront(nil)
    }
    return String(extra.windowNumber)
  }

  /// Returns the keys held at each click on the green button of the normal window, as JSON.
  func greenButtonClicks() -> String {
    guard let window = windows[.normal] as? GreenButtonWindow,
      let json = try? JSONEncoder().encode(window.clicks.map(\.rawValue))
    else { return "the normal window is not open" }
    return String(decoding: json, as: UTF8.self)
  }

  func close(_ window: FixtureWindow) -> String {
    windows.removeValue(forKey: window)?.close()
    return "ok"
  }

  /// Returns the window server's number for the window.
  func raise(_ window: FixtureWindow) -> String {
    guard let window = windows[window] else { return "that window is not open" }
    window.orderFrontRegardless()
    return String(window.windowNumber)
  }

  /// Takes the window off screen and keeps it open. Returns the window server's number for it.
  func hide(_ window: FixtureWindow) -> String {
    guard let window = windows[window] else { return "that window is not open" }
    window.orderOut(nil)
    return String(window.windowNumber)
  }

  /// Returns the window server's number for the window.
  func minimize(_ window: FixtureWindow) -> String {
    guard let window = windows[window] else { return "that window is not open" }
    window.miniaturize(nil)
    return String(window.windowNumber)
  }

  /// Returns the window server's number for one of the windows that go.
  func hideApp() -> String {
    guard let window = windows[.normal] else { return "that window is not open" }
    NSApplication.shared.hide(nil)
    return String(window.windowNumber)
  }

  /// Floats a panel over all of the window. Returns the window server's number for the panel.
  func cover(_ window: FixtureWindow, with kind: FixturePanel) -> String {
    guard let window = windows[window] else { return "that window is not open" }
    // Larger than the window: a panel is listed among its app's windows, so one with the same frame
    // could not be told from the window by frame.
    let panel = NSPanel(
      contentRect: window.frame.insetBy(dx: -10, dy: -10),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.isReleasedWhenClosed = false
    panel.hidesOnDeactivate = false
    panel.animationBehavior = .none
    panel.level = .floating
    panel.ignoresMouseEvents = kind == .clickThrough
    panel.orderFrontRegardless()
    panels.append(panel)
    return String(panel.windowNumber)
  }

  /// Each window gets an offset of its own, so no two start with the same frame.
  private func make(_ kind: FixtureWindow, offset: Double) -> NSWindow {
    let size = kind.startSize
    var style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable]
    if kind != .fixedSize { style.insert(.resizable) }
    let window = kind.windowClass.init(
      contentRect: .zero, styleMask: style, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.animationBehavior = .none
    window.title = "Fixture: \(kind.rawValue)"
    if kind == .minimumSize { window.minSize = size }
    let area = NSScreen.screens.first?.visibleFrame ?? .zero
    let origin = NSPoint(x: area.minX + offset, y: area.maxY - offset - size.height)
    window.setFrame(NSRect(origin: origin, size: size), display: true)
    window.orderFrontRegardless()
    return window
  }
}

extension FixtureWindow {
  fileprivate var windowClass: NSWindow.Type {
    switch self {
    case .normal: GreenButtonWindow.self
    case .minimumSize, .fixedSize: NSWindow.self
    case .movesLate: LateMovingWindow.self
    case .correctsSizeLate: LateCorrectingWindow.self
    }
  }

  fileprivate var startSize: NSSize {
    let size =
      switch self {
      case .normal, .movesLate: FixtureSize.start
      case .minimumSize, .correctsSizeLate: FixtureSize.minimum
      case .fixedSize: FixtureSize.fixed
      }
    return NSSize(width: size.width, height: size.height)
  }
}
