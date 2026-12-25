/// Tells the windows an app opens as it starts, some of which it had last time, from later ones.
package struct AppStart {
  private static let longestWaitForFirstWindow = Duration.seconds(30)

  /// Nil for one that had started before it was found.
  private let launchedAt: ContinuousClock.Instant?
  private var lastWindowAt: ContinuousClock.Instant?

  /// `launchedAt` is nil when macOS does not say, `isLaunching` whether the app has yet to finish
  /// that, and `hasWindows` whether some of its windows were on screen when it was found.
  package init(
    launchedAt: ContinuousClock.Instant?, isLaunching: Bool, hasWindows: Bool,
    foundAt: ContinuousClock.Instant
  ) {
    if isLaunching {
      self.launchedAt = launchedAt ?? foundAt
    } else {
      self.launchedAt = hasWindows ? nil : launchedAt
    }
    lastWindowAt = hasWindows ? foundAt : nil
  }

  package mutating func isStarting(openingWindowAt time: ContinuousClock.Instant) -> Bool {
    guard let launchedAt else { return false }
    let isStarting =
      lastWindowAt.map { time - $0 < OpenedWindow.startingAppSettles }
      ?? (time - launchedAt < Self.longestWaitForFirstWindow)
    if isStarting { lastWindowAt = max(time, lastWindowAt ?? time) }
    return isStarting
  }
}
