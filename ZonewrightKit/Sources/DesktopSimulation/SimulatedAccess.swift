import DesktopKit
import ZoneModel

/// Which apps' windows a simulated desktop lets Zonewright control.
public enum SimulatedAccess: Hashable, Sendable {
  case none
  case apps(Set<AppID>)
  case allApps

  var level: Access {
    switch self {
    case .none: .none
    case .apps: .chosenApps
    case .allApps: .allApps
    }
  }

  func covers(_ app: AppID?) -> Bool {
    switch self {
    case .none: false
    case .apps(let apps): app.map(apps.contains) ?? false
    case .allApps: true
    }
  }
}
