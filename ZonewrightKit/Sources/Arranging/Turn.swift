import DesktopKit

/// The line that commands wait in.
@MainActor
final class Turns {
  private var last: Turn?

  /// Commands take turns in the order given, so each starts from where the last one left the windows,
  /// or has asked them to go. Cancelling the caller reaches the work too, even while it still waits
  /// for its turn.
  func take(_ work: @escaping @MainActor () async -> Outcome) async -> Outcome {
    let current = enqueue(work)
    return await withTaskCancellationHandler {
      await current.value
    } onCancel: {
      current.cancel()
    }
  }

  /// Puts work in line without waiting for it.
  @discardableResult
  func enqueue(_ work: @escaping @MainActor () async -> Outcome) -> Task<Outcome, Never> {
    let previous = last
    let turn = Turn()
    last = turn
    return Task {
      await previous?.waitUntilOver()
      defer { turn.end() }
      guard !Task.isCancelled else { return .nothingToDo(.cancelled) }
      return await Turn.$current.withValue(turn) { await work() }
    }
  }
}

/// A command's place in line. The next one waits until this turn is over, which may be long before
/// the command itself is done.
@MainActor
final class Turn {
  /// The turn of the command that the current task runs.
  @TaskLocal static var current: Turn?
  /// The window that the current command is for, when that was settled before its turn.
  @TaskLocal static var window: WindowID?

  private var isOver = false
  private var waiting: [CheckedContinuation<Void, Never>] = []

  func end() {
    isOver = true
    for continuation in waiting { continuation.resume() }
    waiting = []
  }

  func waitUntilOver() async {
    guard !isOver else { return }
    await withCheckedContinuation { waiting.append($0) }
  }
}
