import ZoneModel

/// A pointer at an edge of a display, which counts only once it has come to rest there. A window that
/// is only passing, to another display or along an edge, does not snap.
struct EdgeRest {
  private static let timeAtOuterEdge = Duration.milliseconds(100)
  /// The pointer does not stop here by itself, so it has to be meant.
  private static let timeBetweenDisplays = Duration.milliseconds(300)
  /// A hand at rest still moves this much.
  private static let stillness = 10.0

  private(set) var target: EdgeTarget
  private(set) var isOver = false
  private var start: ScreenPoint
  private var began: ContinuousClock.Instant

  init(at point: ScreenPoint, target: EdgeTarget, now: ContinuousClock.Instant) {
    self.target = target
    start = point
    began = now
  }

  /// Once it has rested, the target follows the pointer along the edges of the same display.
  mutating func movePointer(
    to point: ScreenPoint, target latest: EdgeTarget, at now: ContinuousClock.Instant
  ) {
    if latest.display != target.display {
      self = EdgeRest(at: point, target: latest, now: now)
      return
    }
    target = latest
    guard !isOver else { return }
    if point.distance(to: start) >= Self.stillness {
      start = point
      began = now
    }
    look(at: now)
  }

  mutating func look(at now: ContinuousClock.Instant) {
    if timeLeft(at: now) <= .zero { isOver = true }
  }

  func timeLeft(at now: ContinuousClock.Instant) -> Duration {
    let needed = target.isBetweenDisplays ? Self.timeBetweenDisplays : Self.timeAtOuterEdge
    return needed - (now - began)
  }
}
