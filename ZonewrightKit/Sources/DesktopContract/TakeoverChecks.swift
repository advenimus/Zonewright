import DesktopKit
import ZoneModel

extension DesktopContract {
  /// A placement counts as confirmed only after a while, and the next one does not wait for that.
  static let takeoverChecks = [
    ContractCheck(
      name: "a later placement of a window takes over from one that is not confirmed yet",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let first = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 760, height: 540)
      let last = try ScreenRect(x: area.x + 400, y: area.y + 150, width: 800, height: 560)

      for window in [FixtureWindow.normal, .movesLate, .minimumSize, .correctsSizeLate] {
        let replaced = try await fixture.beginPlacing(window, at: first)
        let standing = try await fixture.beginPlacing(window, at: last)

        let results = await (replaced.value, standing.value)
        try require(results.0 == [.superseded], "The \(window) window first gave \(results.0).")
        try require(results.1 == [.placed], "The \(window) window then gave \(results.1).")
        try await fixture.requireFrame(of: window, is: last)
      }
    },
    ContractCheck(
      name: "placements of different windows are confirmed side by side", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let left = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 500, height: 400)
      let right = try ScreenRect(x: area.x + 600, y: area.y + 50, width: 500, height: 400)

      let first = try await fixture.beginPlacing(.normal, at: left)
      let second = try await fixture.beginPlacing(.movesLate, at: right)

      let results = await (first.value, second.value)
      try require(results.0 == [.placed], "The first window gave \(results.0).")
      try require(results.1 == [.placed], "The second window gave \(results.1).")
      try await fixture.requireFrame(of: .normal, is: left)
      try await fixture.requireFrame(of: .movesLate, is: right)
    },
    ContractCheck(
      name: "two windows of one app trade places at once", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let left = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 500, height: 400)
      let right = try ScreenRect(x: area.x + 600, y: area.y + 50, width: 500, height: 400)
      for (window, frame) in [(FixtureWindow.normal, left), (.movesLate, right)] {
        let result = try await fixture.place(window, at: frame)
        try require(result == .placed, "Setting up the \(window) window gave \(result).")
      }

      let results = await fixture.desktop.place([
        Placement(window: try fixture.id(.normal), frame: right),
        Placement(window: try fixture.id(.movesLate), frame: left),
      ])

      try require(results == [.placed, .placed], "The results are \(results).")
      try await fixture.requireFrame(of: .normal, is: right)
      try await fixture.requireFrame(of: .movesLate, is: left)
    },
    ContractCheck(
      name: "a held window takes its new frame while an earlier placement is not confirmed yet",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let first = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      let last = try ScreenRect(x: area.x + 400, y: area.y + 150, width: 640, height: 420)
      let replaced = try await fixture.beginPlacing(.normal, at: first)

      let result = try await fixture.placeHeld(.normal, at: last)

      try require(result == .placed, "The held window gave \(result).")
      let earlier = await replaced.value
      try require(earlier == [.superseded], "The earlier placement gave \(earlier).")
      try await fixture.requireFrame(of: .normal, becomes: last)
    },
    ContractCheck(
      name: "a window resized from one side takes over from an earlier placement",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let first = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      let last = try ScreenRect(x: area.x + 240, y: area.y + 50, width: 400, height: 400)
      let replaced = try await fixture.beginPlacing(.normal, at: first)

      let result = try await fixture.resizeHeld(.normal, to: last, keeping: .right)

      try require(result == .placed, "The resized window gave \(result).")
      let earlier = await replaced.value
      try require(earlier == [.superseded], "The earlier placement gave \(earlier).")
      try await fixture.requireFrame(of: .normal, becomes: last)
    },
    ContractCheck(
      name: "the focused window is known while a window of its app is on its way",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let id = try fixture.id(.movesLate)
      let result = await fixture.desktop.focus(id)
      try require(result == .focused, "The movesLate window gave \(result).")
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      let placing = try await fixture.beginPlacing(.movesLate, at: target)
      let began = ContinuousClock.now

      let focused = await fixture.desktop.focusedWindow()

      let duration = ContinuousClock.now - began
      try require(focused == id, "The moving window is not the focused one.")
      try require(duration < .milliseconds(100), "The answer took \(duration).")
      let results = await placing.value
      try require(results == [.placed], "The window gave \(results).")
    },
  ]
}
