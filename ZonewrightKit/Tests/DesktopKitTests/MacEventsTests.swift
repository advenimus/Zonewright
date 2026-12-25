import AppKit
import DesktopKit
import Testing

@Suite("Events of the real desktop")
struct MacEventsTests {
  @Test("a change right after someone starts listening is not lost", .timeLimit(.minutes(1)))
  func hearsChangesAtOnce() async throws {
    let desktop = MacDesktop()
    for _ in 0..<50 {
      // On the main thread, as macOS does it, since AppKit hears it too and can throw elsewhere.
      let events = await MainActor.run {
        let events = desktop.events
        NSWorkspace.shared.notificationCenter.post(
          name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        return events
      }

      try #require(await hears(.spacesChanged, in: events))
    }
  }

  private func hears(_ event: DesktopEvent, in events: AsyncStream<DesktopEvent>) async -> Bool {
    await withTaskGroup { group in
      group.addTask {
        for await heard in events where heard == event { return true }
        return false
      }
      group.addTask {
        try? await Task.sleep(for: .seconds(2))
        return false
      }
      defer { group.cancelAll() }
      return await group.next() ?? false
    }
  }
}
