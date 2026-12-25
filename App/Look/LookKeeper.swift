import AppKit
import Library
import Observation

/// Applies how Zonewright looks and shows up, and saves each new choice.
@MainActor
final class LookKeeper: AppPart {
  private let look: AppLook
  private let preferences: Preferences

  init(look: AppLook = .shared, preferences: Preferences = Preferences()) {
    self.look = look
    self.preferences = preferences
  }

  func start() {
    apply(look.settings)
    Task {
      for await settings in Observations({ [look] in look.settings })
      where settings != preferences.look {
        preferences.look = settings
        apply(settings)
      }
    }
  }

  private func apply(_ settings: LookSettings) {
    NSApp.appearance = settings.appearance.name.flatMap(NSAppearance.init(named:))
    let policy: NSApplication.ActivationPolicy = settings.showsDockIcon ? .regular : .accessory
    guard NSApp.activationPolicy() != policy else { return }
    let window = NSApp.keyWindow
    NSApp.setActivationPolicy(policy)
    // Leaving the Dock takes the app's windows from the front, also the one the choice was made in.
    window?.bringToFront()
  }
}

extension Appearance {
  /// Nil follows the system.
  fileprivate var name: NSAppearance.Name? {
    switch self {
    case .system: nil
    case .light: .aqua
    case .dark: .darkAqua
    }
  }
}
