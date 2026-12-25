import AppKit
import Synchronization

/// Runs accessibility calls off the main thread, one queue per app. Calls to one app keep their
/// order, and an app that hangs holds up only itself.
final class AppQueues: Sendable {
  private let queues = Mutex<[pid_t: DispatchQueue]>([:])

  func run<Value: Sendable>(for app: pid_t, _ work: @escaping @Sendable () -> Value) async -> Value
  {
    await withCheckedContinuation { continuation in
      queue(for: app).async { continuation.resume(returning: work()) }
    }
  }

  private func queue(for app: pid_t) -> DispatchQueue {
    queues.withLock { queues in
      if let queue = queues[app] { return queue }
      queues = queues.filter { NSRunningApplication(processIdentifier: $0.key) != nil }
      let queue = DispatchQueue(label: "zonewright.app.\(app)", qos: .userInitiated)
      queues[app] = queue
      return queue
    }
  }
}
