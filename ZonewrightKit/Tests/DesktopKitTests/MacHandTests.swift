import AppKit
import DesktopKit
import Testing

@Suite("Held keys on the real desktop")
struct MacHandTests {
  @Test(
    "a change of keys over a window of this app is heard too", .timeLimit(.minutes(1)))
  func hearsKeysOverOwnWindows() async throws {
    let changes = await MacDesktop().modifierKeyChanges
    // All four, so that the keys of whoever is at the Mac are not taken for these.
    let keys: ModifierKeys = [.control, .option, .shift, .command]

    try await send([.control, .option, .shift, .command])

    let isHeard = await withTaskGroup { group in
      group.addTask {
        for await held in changes where held.keys == keys { return true }
        return false
      }
      group.addTask {
        try? await Task.sleep(for: .seconds(2))
        return false
      }
      defer { group.cancelAll() }
      return await group.next() ?? false
    }
    #expect(isHeard)
  }

  /// Sends a change of keys to this app alone, as AppKit does while it is in front.
  @MainActor
  private func send(_ flags: NSEvent.ModifierFlags) throws {
    let event = try #require(
      NSEvent.keyEvent(
        with: .flagsChanged, location: .zero, modifierFlags: flags, timestamp: 0,
        windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "",
        isARepeat: false, keyCode: 56))
    NSApplication.shared.sendEvent(event)
  }
}
