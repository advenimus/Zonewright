import AppKit
import Arranging
import DesktopKit
import Library
import Observation
import SwiftUI

/// Shows the tour once Zonewright first has access, and again when asked.
@MainActor
@Observable
final class TourGuide: AppPart {
  private let arranger: Arranger
  private let keys: ShortcutKeys
  private let preferences: Preferences
  @ObservationIgnored private var window: NSWindow?

  init(arranger: Arranger, keys: ShortcutKeys, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.keys = keys
    self.preferences = preferences
  }

  func start() {
    guard !preferences.hasSeenTour else { return }
    Task {
      for await access in Observations({ [arranger] in arranger.access }) {
        guard let access, access != Access.none else { continue }
        if !preferences.hasSeenTour { show() }
        break
      }
    }
  }

  /// Starts at the first step, unless the tour is already open.
  func show() {
    preferences.hasSeenTour = true
    if let window, window.isVisible { return window.bringToFront() }
    let window = makeWindow()
    self.window = window
    window.bringToFront()
  }

  private func makeWindow() -> NSWindow {
    let content = NSHostingController(
      rootView: TourView(arranger: arranger, keys: keys) { [weak self] in self?.window?.close() })
    let window = NSWindow(
      contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered,
      defer: false)
    window.title = "Zonewright Tour"
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    window.contentViewController = content
    // Centering needs the final size, which SwiftUI otherwise sets later.
    window.setContentSize(content.view.fittingSize)
    window.center()
    return window
  }
}
