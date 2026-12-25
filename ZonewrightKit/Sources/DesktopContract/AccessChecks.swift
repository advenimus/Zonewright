import DesktopKit
import ZoneModel

extension DesktopContract {
  static let accessChecks = [
    ContractCheck(
      name: "waiting for access to an app that is allowed ends at once", requiredAccess: .granted
    ) { fixture in
      let isAllowed = await fixture.desktop.waitForAccess(toAppOf: try fixture.id(.normal))

      try require(isAllowed, "The wait ended without access.")
    },
    ContractCheck(
      name: "waiting for access to an app that is not allowed goes on until it is cancelled",
      requiredAccess: .denied
    ) { fixture in
      let desktop = fixture.desktop
      let window = try fixture.id(.normal)
      let waiting = Task { await desktop.waitForAccess(toAppOf: window) }
      try await Task.sleep(for: .milliseconds(50))
      waiting.cancel()

      let isAllowed = await waiting.value

      try require(!isAllowed, "The wait ended with access.")
    },
    ContractCheck(
      name: "windows are listed with their app and size even without access",
      requiredAccess: .denied
    ) { fixture in
      let snapshot = await fixture.desktop.snapshot()
      let id = try fixture.id(.fixedSize)

      guard let window = snapshot.windows.first(where: { $0.id == id }) else {
        throw ContractFailure(description: "The fixed size window is not listed.")
      }
      try require(window.app == fixture.stage.fixtureApp, "The window belongs to another app.")
      try require(
        window.frame.width == 420 && window.frame.height == 300,
        "The window is listed at \(String(window.frame)).")
    },
    ContractCheck(
      name: "without access a window is not moved and the app to ask for is named",
      requiredAccess: .denied
    ) { fixture in
      let area = try await fixture.usableArea()
      let before = try await fixture.frame(of: .normal)
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)

      let result = try await fixture.place(.normal, at: target)

      try require(result == .needsAccess(fixture.stage.fixtureApp), "The result is \(result).")
      let after = try await fixture.frame(of: .normal)
      try require(after == before, "The window moved.")
    },
    ContractCheck(
      name: "without access the front window of the app in front still counts as focused",
      requiredAccess: .denied
    ) { fixture in
      try await fixture.stage.activate()

      let focused = await fixture.desktop.focusedWindow()

      let front = await fixture.desktop.snapshot().windows.first {
        $0.app == fixture.stage.fixtureApp
      }
      try require(front != nil, "The fixture app has no window on screen.")
      try require(focused == front?.id, "The front window is not the focused one.")
    },
    ContractCheck(
      name: "without access a window does not take focus and the app to ask for is named",
      requiredAccess: .denied
    ) { fixture in
      let result = await fixture.desktop.focus(try fixture.id(.normal))

      try require(result == .needsAccess(fixture.stage.fixtureApp), "The result is \(result).")
    },
  ]
}
