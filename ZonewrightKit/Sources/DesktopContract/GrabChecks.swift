import DesktopKit
import ZoneModel

extension DesktopContract {
  static let heldMoveChecks = [
    ContractCheck(
      name: "a grabbed window moves where it is told and keeps its size", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let before = try await fixture.requireFrame(of: .normal)
      let target = try ScreenRect(
        x: area.x + 40, y: area.y + 50, width: before.width, height: before.height)

      let result = await fixture.desktop.moveHeld(try fixture.id(.normal), to: target.origin)

      try require(result == .placed, "The result is \(result).")
      try await fixture.requireFrame(of: .normal, becomes: target)
    },
    ContractCheck(
      name: "a grabbed window that sticks out is left there", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let before = try await fixture.requireFrame(of: .normal)
      let target = try ScreenRect(
        x: area.x + area.width - 200, y: area.y + 50, width: before.width, height: before.height)

      let result = await fixture.desktop.moveHeld(try fixture.id(.normal), to: target.origin)

      try require(result == .placed, "The result is \(result).")
      try await fixture.requireFrame(of: .normal, becomes: target)
    },
    ContractCheck(
      name: "a grabbed window moves while it is brought to the front", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.fixedSize)
      let area = try await fixture.usableArea()
      let before = try await fixture.requireFrame(of: .normal)
      let id = try fixture.id(.normal)
      let target = try ScreenRect(
        x: area.x + 40, y: area.y + 50, width: before.width, height: before.height)

      async let focusing = fixture.desktop.focus(id)
      let moved = await fixture.desktop.moveHeld(id, to: target.origin)
      let focused = await focusing

      try require(moved == .placed, "The move gave \(moved).")
      try require(focused == .focused, "The focus gave \(focused).")
      try await fixture.requireFrame(of: .normal, becomes: target)
      let snapshot = await fixture.desktop.snapshot()
      try require(snapshot.windows.first?.id == id, "The window is not in front.")
    },
    ContractCheck(name: "a closed window that was grabbed is gone", requiredAccess: .granted) {
      fixture in
      let id = try fixture.id(.fixedSize)
      try await fixture.stage.close(.fixedSize)
      try await fixture.waitUntilClosed(id)

      let result = await fixture.desktop.moveHeld(id, to: ScreenPoint(x: 100, y: 100))

      try require(result == .gone, "The result is \(result).")
    },
    ContractCheck(
      name: "without access a grabbed window is not moved and the app to ask for is named",
      requiredAccess: .denied
    ) { fixture in
      let area = try await fixture.usableArea()
      let before = try await fixture.frame(of: .normal)
      let target = ScreenPoint(x: area.x + 40, y: area.y + 50)

      let result = await fixture.desktop.moveHeld(try fixture.id(.normal), to: target)

      try require(result == .needsAccess(fixture.stage.fixtureApp), "The result is \(result).")
      let after = try await fixture.frame(of: .normal)
      try require(after == before, "The window moved.")
    },
  ]

  private static let grabKeys: ModifierKeys = [.control, .option]

  static let grabChecks = [
    ContractCheck(
      name:
        "a drag with the grab keys held is heard with its window, which does not move by itself",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let before = try await fixture.requireFrame(of: .normal)
      let start = before.point(right: 240, down: 160)
      let end = before.point(right: 340, down: 220)

      let heard = try await fixture.input { pointer, events in
        await events.grabWindows(with: GrabKeys(chord: grabKeys))
        try await pointer.press(at: start, holding: grabKeys)
        try await pointer.drag(to: end, holding: grabKeys)
        try await pointer.release(at: end, holding: grabKeys)
      }

      let grabbed = InputEvent.windowGrabbed(
        try fixture.id(.normal), at: start, holding: grabKeys)
      try require(heard.first == grabbed, "It began otherwise.")
      try require(heard.last == .pointerUp(at: end, holding: grabKeys), "It ended otherwise.")
      try require(
        heard.dropLast().last == .pointerDragged(to: end, holding: grabKeys),
        "The last move is not at the end.")
      let after = try await fixture.requireFrame(of: .normal)
      try require(after == before, "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a click with the grab keys held reaches the app once, as it was",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let point = try await fixture.requireFrame(of: .normal).point(right: 240, down: 160)

      let heard = try await fixture.input { pointer, events in
        await events.grabWindows(with: GrabKeys(chord: grabKeys))
        try await pointer.press(at: point, holding: grabKeys)
        try await pointer.release(at: point, holding: grabKeys)
      }

      let click: [InputEvent] = [
        .pointerDown(at: point, holding: grabKeys), .pointerUp(at: point, holding: grabKeys),
      ]
      try require(heard == click, "\(heard.count) events were heard.")
    },
    ContractCheck(
      name: "a window of an app that is excepted cannot be grabbed, also when that comes later",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)
      let point = frame.point(right: 240, down: 160)
      let end = frame.point(right: 280, down: 180)

      let heard = try await fixture.input { pointer, events in
        await events.grabWindows(with: GrabKeys(chord: grabKeys))
        await events.grabWindows(
          with: GrabKeys(chord: grabKeys), except: [fixture.stage.fixtureApp])
        try await pointer.press(at: point, holding: grabKeys)
        try await pointer.drag(to: end, holding: grabKeys)
        try await pointer.release(at: end, holding: grabKeys)
      }

      try require(
        heard.first == .pointerDown(at: point, holding: grabKeys), "The press was held back.")
    },
    ContractCheck(
      name: "with grabbing turned off again a press goes straight to its app",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let point = try await fixture.requireFrame(of: .normal).point(right: 240, down: 160)

      let heard = try await fixture.input { pointer, events in
        await events.grabWindows(with: GrabKeys(chord: grabKeys))
        await events.grabWindows(with: nil)
        try await pointer.press(at: point, holding: grabKeys)
        try await pointer.drag(to: point, holding: [])
        try await pointer.release(at: point, holding: [])
      }

      try require(
        heard.first == .pointerDown(at: point, holding: grabKeys), "The press was held back.")
      try require(
        heard.contains(.pointerDragged(to: point, holding: [])), "The keys were not heard.")
    },
  ]
}
