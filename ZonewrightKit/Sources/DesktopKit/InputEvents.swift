import Synchronization
import ZoneModel

/// The person's input, in order, for one reader.
///
/// A fast mouse moves more often than anything on screen needs to change. When the reader falls
/// behind, only the newest of several moves in a row with the same keys held is kept, so it never
/// works through old ones.
public struct InputEvents: AsyncSequence, Sendable {
  private let queue: InputQueue
  private let arrivals: AsyncStream<Void>
  private let onListenForEscape: @MainActor @Sendable (Bool) -> Void
  private let onGrabWindows: @MainActor @Sendable (GrabKeys?, Set<AppID>) -> Void

  /// `onEnd` runs once the reader stops, or after `finish`.
  public static func make(
    onEnd: @escaping @Sendable () -> Void = {},
    onListenForEscape: @escaping @MainActor @Sendable (Bool) -> Void = { _ in },
    onGrabWindows: @escaping @MainActor @Sendable (GrabKeys?, Set<AppID>) -> Void = { _, _ in }
  ) -> (events: InputEvents, feed: InputFeed) {
    let (arrivals, arrival) = AsyncStream.makeStream(
      of: Void.self, bufferingPolicy: .bufferingNewest(1))
    arrival.onTermination = { _ in onEnd() }
    let queue = InputQueue()
    return (
      InputEvents(
        queue: queue, arrivals: arrivals, onListenForEscape: onListenForEscape,
        onGrabWindows: onGrabWindows),
      InputFeed(queue: queue, arrival: arrival)
    )
  }

  /// Escape is heard only between turning this on and off again, or letting go of the button. macOS
  /// tells of no single key, so meanwhile Zonewright is handed every key the person types. Turn it on
  /// only while there is something for Escape to cancel. It does nothing while the button is up.
  @MainActor
  public func listenForEscape(_ isOn: Bool) {
    onListenForEscape(isOn)
  }

  /// While keys are given, a press with them held takes hold of the window under it. Such a press
  /// moves the window when the pointer moves, and otherwise reaches its app as a click. Nil turns it
  /// off again. The windows of the apps in `except` cannot be taken hold of.
  ///
  /// This is the one thing for which macOS asks Zonewright before a press goes to its app. It needs
  /// access. Asking for the same keys again tries again if macOS did not allow it before.
  @MainActor
  public func grabWindows(with keys: GrabKeys?, except apps: Set<AppID> = []) {
    onGrabWindows(keys, apps)
  }

  public func makeAsyncIterator() -> Iterator {
    Iterator(queue: queue, arrivals: arrivals.makeAsyncIterator())
  }

  public struct Iterator: AsyncIteratorProtocol {
    fileprivate let queue: InputQueue
    fileprivate var arrivals: AsyncStream<Void>.Iterator

    public mutating func next() async -> InputEvent? {
      await next(isolation: #isolation)
    }

    public mutating func next(
      isolation actor: isolated (any Actor)?
    ) async -> InputEvent? {
      while true {
        if !Task.isCancelled, let event = queue.takeFirst() { return event }
        // Asked for even when the task is cancelled, because that is what ends the stream.
        guard await arrivals.next(isolation: actor) != nil else {
          return Task.isCancelled ? nil : queue.takeFirst()
        }
      }
    }
  }
}

/// The sending side of `InputEvents`. It does not keep the reading side alive.
public final class InputFeed: Sendable {
  private let queue: InputQueue
  private let arrival: AsyncStream<Void>.Continuation

  fileprivate init(queue: InputQueue, arrival: AsyncStream<Void>.Continuation) {
    self.queue = queue
    self.arrival = arrival
  }

  public func send(_ event: InputEvent) {
    queue.append(event)
    arrival.yield()
  }

  public func finish() {
    arrival.finish()
  }

  /// Whether the reader has dealt with everything sent and is waiting for more.
  public var isIdle: Bool { queue.isIdle }
}

private final class InputQueue: Sendable {
  private struct State {
    var waiting: [InputEvent] = []
    var readerWaits = false
  }

  private let state = Mutex(State())

  var isIdle: Bool { state.withLock { $0.readerWaits && $0.waiting.isEmpty } }

  func append(_ event: InputEvent) {
    state.withLock { state in
      if case .pointerDragged(_, let keys) = event,
        case .pointerDragged(_, let waitingKeys) = state.waiting.last, keys == waitingKeys
      {
        state.waiting.removeLast()
      }
      state.waiting.append(event)
    }
  }

  func takeFirst() -> InputEvent? {
    state.withLock { state in
      state.readerWaits = state.waiting.isEmpty
      return state.waiting.isEmpty ? nil : state.waiting.removeFirst()
    }
  }
}
