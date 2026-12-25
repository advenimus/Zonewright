/// Stands still until it is told to move.
@MainActor
final class TestClock {
  private(set) var now = ContinuousClock.now

  func advance(by duration: Duration) {
    now += duration
  }
}
