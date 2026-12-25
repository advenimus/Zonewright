import DesktopKit
import ZoneModel

/// Keeps Zonewright from asking for the same app again and again.
struct AccessRequestLimit {
  private static let interval = Duration.seconds(10 * 60)

  /// The key is nil for apps without a bundle identifier, which share one request for all apps.
  private var lastRequest: [AppID?: ContinuousClock.Instant] = [:]

  /// Returns whether the app may be asked for now, and if so counts it as asked.
  mutating func allowsRequest(for app: AppID?, at now: ContinuousClock.Instant) -> Bool {
    if let last = lastRequest[app], now - last < Self.interval { return false }
    lastRequest[app] = now
    return true
  }
}
