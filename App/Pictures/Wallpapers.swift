import AppKit
import DesktopKit
import Observation

/// The wallpapers that the pictures of displays share, and when each may have changed.
@MainActor
@Observable
final class Wallpapers {
  static let shared = Wallpapers()

  let shelf = WallpaperShelf()
  /// Rises each time a wallpaper can have changed.
  private(set) var round = 0

  private init() {
    // macOS does not tell of a new wallpaper. It comes with a Space or a display, or was chosen in
    // System Settings, which the person then leaves for Zonewright.
    let workspace = NSWorkspace.shared.notificationCenter
    follow(workspace, NSWorkspace.activeSpaceDidChangeNotification)
    follow(.default, NSApplication.didBecomeActiveNotification)
    follow(.default, NSApplication.didChangeScreenParametersNotification) { shelf in
      shelf.keepOnlyConnected()
    }
  }

  private func follow(
    _ center: NotificationCenter, _ name: Notification.Name,
    first tidy: @escaping @MainActor (WallpaperShelf) -> Void = { _ in }
  ) {
    Task { [weak self] in
      for await _ in center.notifications(named: name).map({ _ in () }) {
        guard let self else { return }
        tidy(shelf)
        round += 1
      }
    }
  }
}
