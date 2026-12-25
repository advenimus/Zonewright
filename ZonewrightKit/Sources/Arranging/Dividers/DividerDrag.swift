import DesktopKit
import Foundation
import ZoneModel

/// One drag of a divider, from taking hold of it until the windows at it have come to rest.
///
/// This only decides. It is told where the pointer goes and what the windows did, and says what to ask
/// of which window next. Each app is asked one thing at a time, so what it is asked next is always
/// where the pointer is by then. A window never grows into the place of one that has yet to make room.
struct DividerDrag {
  struct Step {
    let window: Window
    let frame: ScreenRect
    let keptEdge: ScreenEdge
    fileprivate let distance: Double
  }

  private struct Progress {
    /// How far the window was last asked to come along.
    var asked = 0.0
    /// How far it has come, which differs when it is slow, or does not get that small.
    var reached: Double
    var mustBeAskedAgain = false
    var timesAskedAgain = 0
    /// Tells which window has waited longest for its app.
    var lastTurn = 0
    /// Whether it is known to stay as it is now.
    var isAtRest = true

    /// An app that never gets a window right is not asked forever.
    mutating func askAgain() {
      let mostTimes = 3
      guard timesAskedAgain < mostTimes else { return }
      timesAskedAgain += 1
      mustBeAskedAgain = true
    }
  }

  let id = UUID()
  let found: FoundDivider
  private let facing: [WindowID: Set<WindowID>]
  private var start: ScreenPoint
  /// How far the line had come when it was taken hold of at `start`.
  private var distanceAtStart = 0.0
  private var pointer: ScreenPoint
  private var smallest: [WindowID: Double]
  private var travel: ClosedRange<Double>
  private var progress: [WindowID: Progress]
  private var turns = 0
  /// Nil stands for all apps without a bundle identifier.
  private var busyApps: Set<AppID?> = []
  private(set) var isReleased = false
  private(set) var isStopped = false
  /// Whether the person has gone on to something else while the windows still come to rest.
  private(set) var isLeft = false
  /// Whether nothing is asked for now, as the person may be about to move one of the windows.
  private(set) var isOnHold = false

  init(_ found: FoundDivider, at point: ScreenPoint, smallest: [WindowID: Double]) {
    self.found = found
    let divider = found.divider
    start = point
    pointer = point
    self.smallest = smallest
    travel = divider.travel(smallest: smallest, beside: found.others)
    facing = Dictionary(uniqueKeysWithValues: found.windows.map { ($0.id, divider.facing($0.id)) })
    progress = Dictionary(
      uniqueKeysWithValues: found.windows.map {
        ($0.id, Progress(reached: divider.distance(reachedBy: $0.frame, for: $0.id)))
      })
  }

  private var axis: DividerAxis { found.divider.axis }

  /// How far the line has come. It follows the pointer without waiting for the windows.
  var distance: Double {
    let wanted = distanceAtStart + pointer.distance(from: start, across: axis)
    return min(max(wanted.rounded(), travel.lowerBound), travel.upperBound)
  }

  var handle: DividerHandle {
    DividerHandle(
      axis: axis, frame: found.handle.moved(by: distance, across: axis), isDragged: !isReleased)
  }

  // MARK: The person

  mutating func movePointer(to point: ScreenPoint) {
    if !isReleased { pointer = point }
  }

  mutating func release() {
    isReleased = true
  }

  /// The person takes hold of the line again before the windows have come to rest.
  mutating func grabAgain(at point: ScreenPoint) {
    distanceAtStart = distance
    start = point
    pointer = point
    isReleased = false
    isLeft = false
    isOnHold = false
  }

  mutating func leave() {
    isLeft = true
  }

  mutating func putOnHold() {
    isOnHold = true
  }

  mutating func goOn() {
    isOnHold = false
  }

  /// Nothing more is asked of any window.
  mutating func stop() {
    isStopped = true
  }

  // MARK: The windows

  var isWaitingForApps: Bool { !busyApps.isEmpty }

  /// Whether what comes next depends on the button, which is down on the line or elsewhere.
  var isWaitingForPerson: Bool { !isStopped && (!isReleased || isOnHold) }

  /// Those that may still change by themselves, with what each was asked to take.
  var windowsNotAtRest: [(window: Window, asked: ScreenRect)] {
    found.windows.compactMap { window in
      guard let progress = progress[window.id], !progress.isAtRest,
        let asked = found.divider.frame(of: window.id, movedBy: progress.asked)
      else { return nil }
      return (window, asked)
    }
  }

  /// What to ask next, of the window that has waited longest, or nil while there is nothing to ask of
  /// an app that is free.
  mutating func beginStep() -> Step? {
    guard !isStopped, !isOnHold else { return nil }
    let ready = found.windows.filter { window in
      guard let progress = progress[window.id], !busyApps.contains(window.app) else { return false }
      return progress.mustBeAskedAgain || progress.asked != target(of: window.id)
    }
    let next = ready.min { lastTurn(of: $0) < lastTurn(of: $1) }
    guard let next else { return nil }
    let distance = target(of: next.id)
    guard let frame = found.divider.frame(of: next.id, movedBy: distance) else { return nil }
    turns += 1
    busyApps.insert(next.app)
    progress[next.id]?.asked = distance
    progress[next.id]?.lastTurn = turns
    progress[next.id]?.mustBeAskedAgain = false
    progress[next.id]?.isAtRest = false
    return Step(
      window: next, frame: frame, keptEdge: found.divider.keptEdge(of: next.id), distance: distance)
  }

  private func lastTurn(of window: Window) -> Int { progress[window.id]?.lastTurn ?? 0 }

  /// As far as the line has come, but not into a window across it that has yet to make room. One that
  /// was asked to grow may still do so, and counts as if it had.
  private func target(of window: WindowID) -> Double {
    let across = (facing[window] ?? []).compactMap { progress[$0] }
    if found.divider.before[window] != nil {
      return across.map { min($0.reached, $0.asked) }.reduce(distance, min)
    }
    return across.map { max($0.reached, $0.asked) }.reduce(distance, max)
  }

  /// The app has answered and its window has this frame. One longer than was asked is final.
  mutating func finish(_ step: Step, at frame: ScreenRect) {
    busyApps.remove(step.window.app)
    see(step.window.id, at: frame)
    if isTooLong(frame, askedFor: step.frame) { stopAtSmallest(step.window.id, frame) }
  }

  /// The app did not do it. A window that was to get smaller stops the line for the rest of this
  /// drag. One that was to grow leaves a gap, and is asked again when the line moves on.
  mutating func refuse(_ step: Step) {
    busyApps.remove(step.window.app)
    let window = step.window.id
    guard let progress = progress[window],
      let current = found.divider.frame(of: window, movedBy: progress.reached),
      isTooLong(current, askedFor: step.frame)
    else { return }
    stopAtSmallest(window, current)
    // Counts as asked for what it has, so that an app that hangs is not asked for it again.
    let distance = target(of: window)
    self.progress[window]?.asked = distance
  }

  private mutating func see(_ window: WindowID, at frame: ScreenRect) {
    let reached = found.divider.distance(reachedBy: frame, for: window)
    progress[window]?.reached = reached
  }

  /// Whether a window kept more than it was asked to. That is its smallest size, or its app is slow.
  func isTooLong(_ frame: ScreenRect, askedFor asked: ScreenRect) -> Bool {
    frame.length(across: axis) >= asked.length(across: axis) + 1
  }

  /// The window has settled at this frame, though it was asked for a smaller one.
  private mutating func stopAtSmallest(_ window: WindowID, _ frame: ScreenRect) {
    smallest[window] = frame.length(across: axis)
    travel = found.divider.travel(smallest: smallest, beside: found.others)
  }

  /// The window has stopped changing.
  mutating func settle(_ window: WindowID, at frame: ScreenRect, askedFor asked: ScreenRect) {
    see(window, at: frame)
    progress[window]?.isAtRest = true
    if isTooLong(frame, askedFor: asked) { stopAtSmallest(window, frame) }
    let resting = frame.moved(to: found.divider.keptEdge(of: window), of: asked)
    if !frame.hasOrigin(of: resting) { progress[window]?.askAgain() }
  }
}
