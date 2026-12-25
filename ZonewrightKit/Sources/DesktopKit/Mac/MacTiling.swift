import Foundation

/// The window tiling switches as macOS keeps them. Its own settings page writes the same ones.
struct MacTiling {
  static let domain = "com.apple.WindowManager"

  let domain: String

  func switchesOn() -> Set<TilingSwitch> {
    CFPreferencesAppSynchronize(domain as CFString)
    return Set(TilingSwitch.allCases.filter(isOn))
  }

  /// macOS saves nothing for a switch that nobody has touched, and those are on.
  private func isOn(_ tiling: TilingSwitch) -> Bool {
    let saved = CFPreferencesCopyAppValue(tiling.key as CFString, domain as CFString)
    return saved as? Bool ?? true
  }

  func turnOff(_ switches: Set<TilingSwitch>) {
    for tiling in switches {
      CFPreferencesSetAppValue(tiling.key as CFString, kCFBooleanFalse, domain as CFString)
    }
    if !CFPreferencesAppSynchronize(domain as CFString) {
      Log.desktop.error("The macOS window tiling switches were not saved.")
    }
  }
}

extension TilingSwitch {
  fileprivate var key: String {
    switch self {
    case .sideEdges: "EnableTilingByEdgeDrag"
    case .topEdge: "EnableTopTilingByEdgeDrag"
    case .optionKey: "EnableTilingOptionAccelerator"
    }
  }
}
