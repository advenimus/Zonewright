import DesktopKit
import ZoneModel

extension DesktopContract {
  static let focusChecks = [
    ContractCheck(
      name: "a window that is given focus becomes the focused window, in front of the others",
      requiredAccess: .granted
    ) { fixture in
      for window in [FixtureWindow.fixedSize, .normal] {
        let id = try fixture.id(window)

        let result = await fixture.desktop.focus(id)

        try require(result == .focused, "The \(window) window gave \(result).")
        let focused = await fixture.desktop.focusedWindow()
        try require(focused == id, "The \(window) window is not the focused one.")
        let snapshot = await fixture.desktop.snapshot()
        try require(snapshot.windows.first?.id == id, "The \(window) window is not in front.")
        let front = await fixture.desktop.frontWindow()
        try require(front == id, "The \(window) window is not the front one of its app.")
      }
    },
    ContractCheck(
      name: "a window with the same frame as the focused one is not taken for it",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let shared = try ScreenRect(x: area.x + 300, y: area.y + 200, width: 640, height: 420)
      let id = try fixture.id(.movesLate)
      let result = await fixture.desktop.focus(id)
      try require(result == .focused, "The movesLate window gave \(result).")
      for window in [FixtureWindow.normal, .movesLate] {
        let result = try await fixture.place(window, at: shared)
        try require(result == .placed, "Setting up the \(window) window gave \(result).")
      }
      try await fixture.stage.raise(.normal)

      let focused = await fixture.desktop.focusedWindow()

      try require(focused == id || focused == nil, "Another window is taken for the focused one.")
    },
    ContractCheck(
      name: "handing the front back returns it to the window that was there",
      requiredAccess: .granted
    ) { fixture in
      let id = try fixture.id(.fixedSize)
      let result = await fixture.desktop.focus(id)
      try require(result == .focused, "The fixedSize window gave \(result).")
      try await fixture.stage.bringOwnAppForward()

      await fixture.desktop.handBackFront()

      let focused = await fixture.desktop.focusedWindow()
      try require(focused == id, "The window that was in front is not the focused one.")
    },
    ContractCheck(name: "a closed window does not take focus", requiredAccess: .granted) {
      fixture in
      let id = try fixture.id(.normal)
      try await fixture.stage.close(.normal)

      let result = await fixture.desktop.focus(id)

      try require(result == .gone, "The closed window gave \(result).")
    },
  ]
}
