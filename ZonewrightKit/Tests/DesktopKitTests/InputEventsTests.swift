import DesktopKit
import Testing
import ZoneModel

@Suite("Input events")
struct InputEventsTests {
  @Test("of several moves that wait to be read only the newest is kept, and nothing else is lost")
  func keepsTheNewestMove() async {
    let (stream, feed) = InputEvents.make()
    let events: [InputEvent] = [
      down(1), move(2), move(3), move(4), up(5), down(6), move(7), .dragCancelled,
      move(8), move(9), up(10),
    ]
    for event in events { feed.send(event) }
    feed.finish()

    var read: [InputEvent] = []
    for await event in stream { read.append(event) }

    #expect(
      read == [
        down(1), move(4), up(5), down(6), move(7), .dragCancelled, move(9), up(10),
      ])
  }

  @Test("a move is kept when the next one is made with other keys held")
  func keepsEachChangeOfKeys() async {
    let (stream, feed) = InputEvents.make()
    let events = [
      down(1), move(2), move(3, holding: .shift), move(4, holding: .shift), move(5), up(6),
    ]
    for event in events { feed.send(event) }
    feed.finish()

    var read: [InputEvent] = []
    for await event in stream { read.append(event) }

    #expect(read == [down(1), move(2), move(4, holding: .shift), move(5), up(6)])
  }

  @Test("a reader that keeps up gets every move", .timeLimit(.minutes(1)))
  func deliversEachMove() async {
    let (events, feed) = InputEvents.make()
    var reader = events.makeAsyncIterator()
    for x in 1...3 {
      feed.send(move(Double(x)))
      #expect(await reader.next() == move(Double(x)))
    }
  }

  @Test("the source is told when its reader is cancelled while waiting", .timeLimit(.minutes(1)))
  func tellsWhenAWaitingReaderIsCancelled() async {
    let (ends, end) = AsyncStream.makeStream(of: Void.self)
    let (events, feed) = InputEvents.make(onEnd: { end.finish() })
    let reading = Task { for await _ in events {} }
    while !feed.isIdle { await Task.yield() }

    reading.cancel()

    for await _ in ends {}
  }

  @Test("the source is told when its reader is cancelled while busy", .timeLimit(.minutes(1)))
  func tellsWhenABusyReaderIsCancelled() async {
    let (ends, end) = AsyncStream.makeStream(of: Void.self)
    let (events, feed) = InputEvents.make(onEnd: { end.finish() })
    feed.send(down(1))
    feed.send(up(2))
    let reading = Task {
      var read: [InputEvent] = []
      for await event in events {
        read.append(event)
        withUnsafeCurrentTask { $0?.cancel() }
      }
      return read
    }

    #expect(await reading.value == [down(1)])
    for await _ in ends {}
  }

  @Test("the source is told when the reader has heard enough", .timeLimit(.minutes(1)))
  func tellsWhenTheReaderLeaves() async {
    let (ends, end) = AsyncStream.makeStream(of: Void.self)
    let feed = await readOne(onEnd: { end.finish() })

    for await _ in ends {}
    feed.send(move(2))
  }

  private func readOne(onEnd: @escaping @Sendable () -> Void) async -> InputFeed {
    let (events, feed) = InputEvents.make(onEnd: onEnd)
    feed.send(down(1))
    for await _ in events { break }
    return feed
  }

  private func down(_ x: Double) -> InputEvent {
    .pointerDown(at: ScreenPoint(x: x, y: 0), holding: [])
  }

  private func move(_ x: Double, holding keys: ModifierKeys = []) -> InputEvent {
    .pointerDragged(to: ScreenPoint(x: x, y: 0), holding: keys)
  }

  private func up(_ x: Double) -> InputEvent {
    .pointerUp(at: ScreenPoint(x: x, y: 0), holding: [])
  }
}
