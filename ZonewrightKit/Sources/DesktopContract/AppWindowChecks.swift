import DesktopKit
import ZoneModel

extension DesktopContract {
  static let appWindowChecks = [
    ContractCheck(
      name: "a minimized window is listed with its app's windows and can be shown and placed",
      requiredAccess: .granted
    ) { fixture in
      let id = try fixture.id(.normal)
      try await fixture.stage.minimize(.normal)

      try await fixture.requireListed(id)
      let shown = await fixture.desktop.reveal(id)

      try require(shown == .shown, "The result is \(shown).")
      try await fixture.requirePlaceable(.normal)
    },
    ContractCheck(
      name: "the windows of a hidden app are listed and can be shown and placed",
      requiredAccess: .granted
    ) { fixture in
      let id = try fixture.id(.normal)
      try await fixture.stage.hideApp()

      try await fixture.requireListed(id)
      let shown = await fixture.desktop.reveal(id)

      try require(shown == .shown, "The result is \(shown).")
      try await fixture.requirePlaceable(.normal)
    },
    ContractCheck(
      name: "an app whose windows are all hidden still counts as having windows",
      requiredAccess: .granted
    ) { fixture in
      let app = fixture.stage.fixtureApp
      try await fixture.stage.hideApp()

      let apps = await fixture.desktop.appsWithWindows()

      try require(apps.contains(app), "The apps with windows do not include the fixture app.")
    },
    ContractCheck(
      name: "showing a window that is on screen or closed says so", requiredAccess: .granted
    ) { fixture in
      let open = try fixture.id(.normal)
      let closed = try fixture.id(.fixedSize)
      try await fixture.stage.close(.fixedSize)
      try await fixture.waitUntilClosed(closed)

      let shown = await fixture.desktop.reveal(open)
      let gone = await fixture.desktop.reveal(closed)

      try require(shown == .shown, "The open window gave \(shown).")
      try require(gone == .gone, "The closed window gave \(gone).")
    },
    ContractCheck(
      name: "without access an app is named, and only its windows on screen are listed",
      requiredAccess: .denied
    ) { fixture in
      let app = fixture.stage.fixtureApp
      let shown = try fixture.id(.normal)
      let minimized = try fixture.id(.fixedSize)
      try await fixture.stage.minimize(.fixedSize)

      let listed = await fixture.desktop.windows(of: [app])
      let result = await fixture.desktop.reveal(minimized)

      let ids = Set(listed.windows.map(\.id))
      try require(listed.denied == [app], "The apps denied are \(listed.denied).")
      try require(ids.contains(shown) && !ids.contains(minimized), "The windows are \(ids).")
      try require(result == .needsAccess(app), "The result is \(result).")
    },
    ContractCheck(
      name: "an app that is not installed has no windows and cannot be opened",
      requiredAccess: .granted
    ) { fixture in
      let app = AppID(rawValue: "io.github.advenimus.zonewright.no-such-app")

      let listed = await fixture.desktop.windows(of: [app])
      var failure: (any Error)?
      do { try await fixture.desktop.open(app) } catch { failure = error }

      try require(listed == AppWindows(windows: [], denied: []), "It is listed as \(listed).")
      try require(
        failure as? DesktopError == .appNotFound(app),
        "Opening it gave \(String(describing: failure)).")
    },
  ]
}

extension Fixture {
  fileprivate func requireListed(_ window: WindowID) async throws {
    let listed = await desktop.windows(of: [stage.fixtureApp])
    let ids = Set(listed.windows.map(\.id))
    try require(ids.contains(window), "The app's windows are \(ids), without \(window).")
    try require(listed.denied.isEmpty, "The app is denied.")
    let isShown = await desktop.snapshot().windows.contains { $0.id == window }
    try require(!isShown, "The window is still on screen.")
  }

  fileprivate func requirePlaceable(_ window: FixtureWindow) async throws {
    let area = await desktop.snapshot().displays.first?.usableArea
    guard let area else { throw ContractFailure(description: "There is no display.") }
    let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
    let result = try await place(window, at: target)
    try require(result == .placed, "Placing it gave \(result).")
    try await requireFrame(of: window, is: target)
  }
}
