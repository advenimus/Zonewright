import DesktopKit
import ZoneModel

extension DesktopContract {
  static let handChecks = [
    ContractCheck(
      name: "modifier keys held with no button down are heard", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)
      try await fixture.stage.pointer.move(to: frame.point(right: 240, down: 160))
      let changes = await fixture.desktop.modifierKeyChanges
      let listening = Task {
        var heard: [(keys: ModifierKeys, age: Duration)] = []
        for await held in changes {
          heard.append((held.keys, .now - held.since))
          if heard.count == 2 { break }
        }
        return heard
      }
      defer { listening.cancel() }

      try await fixture.stage.pointer.holdKeys(.shift)
      try await fixture.stage.pointer.holdKeys([])

      let timeout = Task {
        try await Task.sleep(for: .seconds(2))
        listening.cancel()
      }
      defer { timeout.cancel() }
      let heard = await listening.value
      try require(heard.map(\.keys) == [.shift, []], "The keys were not heard as they were held.")
      try require(
        heard.allSatisfy { $0.age < .seconds(1) }, "The keys are \(heard.map(\.age)) old.")
    },
    ContractCheck(
      name: "the hand is told of: where the pointer is, a button held, and a press just made",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let point = try await fixture.requireFrame(of: .normal).point(right: 240, down: 160)

      try await fixture.stage.pointer.press(at: point, holding: [])
      let pressed = await fixture.desktop.handState()
      try await fixture.stage.pointer.release(at: point, holding: [])
      let released = await fixture.desktop.handState()

      guard let pressed, let released else {
        throw ContractFailure(description: "macOS does not tell of the hand.")
      }
      try require(pressed.pointer == point, "The pointer is elsewhere.")
      try require(pressed.isButtonDown && !released.isButtonDown, "The button is told wrongly.")
      try require(
        pressed.timeSinceLastPress < .seconds(2), "The press is \(pressed.timeSinceLastPress) old.")
    },
  ]
}
