import DesktopKit
import ZoneModel

extension DesktopContract {
  static let pointerChecks = [
    ContractCheck(
      name: "the pointer is heard where it goes over another app's window", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)
      let end = frame.point(right: 240, down: 160)
      let moves = await fixture.desktop.pointerMoves
      let listening = Task { await moves.first { $0 == end } }
      defer { listening.cancel() }

      try await fixture.stage.pointer.move(to: frame.point(right: 200, down: 120))
      try await fixture.stage.pointer.move(to: end)

      let timeout = Task {
        try await Task.sleep(for: .seconds(2))
        listening.cancel()
      }
      defer { timeout.cancel() }
      let heard = await listening.value
      try require(heard == end, "The pointer was not heard.")
      let found = await fixture.desktop.pointerLocation()
      try require(found == end, "The pointer is said to be at \(String(describing: found)).")
    }
  ]

  static let inputChecks = [
    ContractCheck(
      name: "a drag in another app is heard from press to release, with place and held keys",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)
      let start = frame.point(right: 240, down: 14)
      let end = frame.point(right: 340, down: 74)

      let heard = try await fixture.input { pointer in
        try await pointer.press(at: start, holding: [])
        try await pointer.drag(to: end, holding: .shift)
        try await pointer.release(at: end, holding: .shift)
      }

      try require(heard.first == .pointerDown(at: start, holding: []), "It began otherwise.")
      try require(heard.last == .pointerUp(at: end, holding: .shift), "It ended otherwise.")
      try require(
        heard.dropLast().last == .pointerDragged(to: end, holding: .shift),
        "The last move is not at the end.")
    },
    ContractCheck(
      name: "a key pressed or let go during a drag is heard while the pointer rests",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let point = try await fixture.requireFrame(of: .normal).point(right: 240, down: 160)

      let heard = try await fixture.input { pointer in
        try await pointer.press(at: point, holding: [])
        try await pointer.drag(to: point, holding: .shift)
        try await pointer.drag(to: point, holding: [])
        try await pointer.release(at: point, holding: [])
      }

      try require(
        heard.contains(.pointerDragged(to: point, holding: .shift)), "The press was not heard.")
      try require(
        heard.dropLast().last == .pointerDragged(to: point, holding: []),
        "Letting go was not heard.")
    },
    ContractCheck(
      name: "Escape during a drag is heard once it is listened for", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let point = try await fixture.requireFrame(of: .normal).point(right: 240, down: 160)

      let heard = try await fixture.input { pointer, events in
        try await pointer.press(at: point, holding: [])
        await events.listenForEscape(true)
        try await pointer.pressEscape()
        try await pointer.release(at: point, holding: [])
      }

      try require(heard.contains(.dragCancelled), "Escape was not heard.")
    },
    ContractCheck(
      name: "Escape is not heard before it is listened for, nor afterwards",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let point = try await fixture.requireFrame(of: .normal).point(right: 240, down: 160)

      let heard = try await fixture.input { pointer, events in
        await events.listenForEscape(true)
        try await pointer.press(at: point, holding: [])
        try await pointer.pressEscape()
        await events.listenForEscape(true)
        await events.listenForEscape(false)
        try await pointer.pressEscape()
        try await pointer.release(at: point, holding: [])
      }

      try require(!heard.contains(.dragCancelled), "Escape was heard.")
    },
  ]

  /// Windows are moved straight up. macOS leaves one that goes down or to the right a point short of
  /// the pointer, and holds one that goes sideways where its edges line up with those of another.
  static let draggedWindowChecks = [
    ContractCheck(
      name: "a window dragged by its title bar moves with the pointer and keeps its size",
      requiredAccess: .granted
    ) { fixture in
      let (before, after) = try await fixture.drag(
        fromRight: 240, down: 14, byX: 0, y: -40, holding: .shift)

      let moved = try ScreenRect(
        x: before.x, y: before.y - 40, width: before.width, height: before.height)
      try require(after.matches(moved), "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a drag that begins inside a window leaves it where it is", requiredAccess: .granted
    ) { fixture in
      let (before, after) = try await fixture.drag(
        fromRight: 240, down: 160, byX: 100, y: 60, holding: .shift)

      try require(after == before, "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a window dragged by its left edge changes its size and keeps its right edge",
      requiredAccess: .granted
    ) { fixture in
      let (before, after) = try await fixture.drag(
        fromRight: 1, down: 160, byX: -60, y: 0, holding: [])

      try before.requireWidened(to: after)
      try require(
        after.x + after.width == before.x + before.width && after.y == before.y
          && after.height == before.height, "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a window dragged by its rounded corner, inside its edges, changes its size",
      requiredAccess: .granted
    ) { fixture in
      let width = try await fixture.requireFrame(of: .normal).width
      let (before, after) = try await fixture.drag(
        fromRight: width - 7, down: 7, byX: 60, y: 0, holding: [])

      try before.requireWidened(to: after)
      try require(
        after.origin == before.origin && after.height == before.height,
        "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "with Shift held a window dragged by an edge keeps its proportions, and grows evenly",
      requiredAccess: .granted
    ) { fixture in
      let (before, after) = try await fixture.drag(
        fromRight: 1, down: 160, byX: -60, y: 0, holding: .shift)

      try before.requireWidened(to: after)
      let height = after.width * before.height / before.width
      let growth = after.height - before.height
      try require(
        abs(after.height - height) <= 1 && abs(before.y - after.y - growth / 2) <= 1
          && after.x + after.width == before.x + before.width,
        "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "with Shift held a corner dragged straight to the side leaves the window as it is",
      requiredAccess: .granted
    ) { fixture in
      let width = try await fixture.requireFrame(of: .normal).width
      let (before, after) = try await fixture.drag(
        fromRight: width - 7, down: 7, byX: 60, y: 0, holding: .shift)

      try require(after == before, "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a drag that begins with Shift and Control held is a plain press, and moves the window",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let before = try await fixture.requireFrame(of: .normal)
      let start = before.point(right: 240, down: 14)
      let end = before.point(right: 240, down: -26)
      let keys: ModifierKeys = [.shift, .control]

      let heard = try await fixture.input { pointer in
        try await pointer.press(at: start, holding: keys)
        try await pointer.drag(to: end, holding: keys)
        try await pointer.release(at: end, holding: keys)
      }

      try require(heard.first == .pointerDown(at: start, holding: keys), "It began otherwise.")
      let after = try await fixture.requireFrame(of: .normal)
      let moved = try ScreenRect(
        x: before.x, y: before.y - 40, width: before.width, height: before.height)
      try require(after.matches(moved), "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a title bar drag that begins with only Control held leaves the window where it is",
      requiredAccess: .granted
    ) { fixture in
      let (before, after) = try await fixture.drag(
        fromRight: 240, down: 14, byX: 0, y: -40, holding: .control)

      try require(after == before, "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a window goes on moving when Control is pressed while it is dragged",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let before = try await fixture.requireFrame(of: .normal)
      let end = before.point(right: 240, down: -26)

      let heard = try await fixture.input { pointer in
        try await pointer.press(at: before.point(right: 240, down: 14), holding: [])
        try await pointer.drag(to: before.point(right: 240, down: -6), holding: [])
        try await pointer.drag(to: end, holding: .control)
        try await pointer.release(at: end, holding: .control)
      }

      try require(heard.last == .pointerUp(at: end, holding: .control), "It ended otherwise.")
      try require(
        heard.dropLast().last == .pointerDragged(to: end, holding: .control),
        "The last move is not at the end.")
      let after = try await fixture.requireFrame(of: .normal)
      let moved = try ScreenRect(
        x: before.x, y: before.y - 40, width: before.width, height: before.height)
      try require(after.matches(moved), "The window went to \(String(after)).")
    },
    ContractCheck(
      name: "a window given another size while dragged keeps it, and the drag moves it on",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.requireDragMovesOn { given in
        try await fixture.placeHeld(.normal, at: given)
      }
    },
    ContractCheck(
      name: "a window placed as usual while dragged keeps its size too, and the drag moves it on",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.requireDragMovesOn { given in
        try await fixture.place(.normal, at: given)
      }
    },
  ]
}

extension Fixture {
  /// Drags the normal window and returns its frame before and after.
  fileprivate func drag(
    fromRight right: Double, down: Double, byX x: Double, y: Double, holding keys: ModifierKeys
  ) async throws -> (before: ScreenRect, after: ScreenRect) {
    try await stage.raise(.normal)
    let before = try await requireFrame(of: .normal)
    _ = try await input { pointer in
      try await pointer.press(at: before.point(right: right, down: down), holding: keys)
      let end = before.point(right: right + x, down: down + y)
      try await pointer.drag(to: end, holding: keys)
      try await pointer.release(at: end, holding: keys)
    }
    return (before, try await requireFrame(of: .normal))
  }

  /// Gives the normal window another frame halfway through a drag.
  fileprivate func requireDragMovesOn(
    after place: (ScreenRect) async throws -> PlacementResult
  ) async throws {
    try await stage.raise(.normal)
    let before = try await requireFrame(of: .normal)
    let start = before.point(right: 240, down: 14)
    let middle = before.point(right: 340, down: 74)
    let end = before.point(right: 380, down: 104)
    let given = try ScreenRect(x: middle.x - 150, y: middle.y - 14, width: 600, height: 400)

    _ = try await input { pointer in
      try await pointer.press(at: start, holding: [])
      try await pointer.drag(to: middle, holding: [])
      let result = try await place(given)
      try require(result == .placed, "The result is \(result).")
      // A held placement is not waited for, and macOS loses a move that comes in the middle of it.
      try await requireFrame(of: .normal, becomes: given)
      try await pointer.drag(to: end, holding: [])
      try await pointer.release(at: end, holding: [])
    }

    let after = try await requireFrame(of: .normal)
    let expected = try ScreenRect(x: given.x + 40, y: given.y + 30, width: 600, height: 400)
    try require(after.matches(expected), "The window went to \(String(after)).")
  }
}

extension ScreenRect {
  /// After a side was dragged out by 60 points. How much wider the window gets is up to macOS, which
  /// counts from the pointer's first move rather than from the press, and lets a side stick for a while
  /// to those of other windows.
  fileprivate func requireWidened(to after: ScreenRect) throws {
    try require(
      after.width >= width + 30 && after.width <= width + 60,
      "The window went to \(String(after)).")
  }
}
