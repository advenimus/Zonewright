import DesktopKit
import ZoneModel

extension DesktopContract {
  static let openingChecks = [
    ContractCheck(
      name: "each window an app opens is told of once, and not those that were there",
      requiredAccess: .granted
    ) { fixture in
      var expected: [WindowID] = []

      let opened = try await fixture.windowsOpened {
        expected.append(try await fixture.stage.open(.standard))
        expected.append(try await fixture.stage.open(.standard))
      }

      let app = fixture.stage.fixtureApp
      try require(
        opened == expected.map { OpenedWindow(window: $0, app: app, isAppStarting: false) },
        "The windows told of are \(opened).")
    },
    ContractCheck(
      name: "a window that comes back from being minimized was not opened",
      requiredAccess: .granted
    ) { fixture in
      let window = try fixture.id(.normal)

      let opened = try await fixture.windowsOpened {
        try await fixture.stage.minimize(.normal)
        let result = await fixture.desktop.reveal(window)
        try require(result == .shown, "Showing it gave \(result).")
      }

      try require(opened.isEmpty, "The windows told of are \(opened).")
    },
    ContractCheck(
      name: "a dialog, a sheet, a panel and a tab are no new windows", requiredAccess: .granted
    ) { fixture in
      let opened = try await fixture.windowsOpened {
        _ = try await fixture.stage.open(.dialog)
        _ = try await fixture.stage.cover(.fixedSize, with: .solid)
        _ = try await fixture.stage.open(.tab)
        _ = try await fixture.stage.open(.sheet)
      }

      try require(opened.isEmpty, "The windows told of are \(opened).")
    },
    ContractCheck(
      name: "without access to an app its new windows are not told of", requiredAccess: .denied
    ) { fixture in
      let opened = try await fixture.windowsOpened {
        _ = try await fixture.stage.open(.standard)
      }

      try require(opened.isEmpty, "The windows told of are \(opened).")
    },
  ]
}

extension Fixture {
  /// Long enough for macOS to tell of the last window, and of one told of twice.
  private static let waitForOpenings = Duration.milliseconds(1500)

  /// The windows of the fixture app that the desktop tells of while something is done.
  fileprivate func windowsOpened(during action: () async throws -> Void) async throws
    -> [OpenedWindow]
  {
    let windows = desktop.openedWindows
    let app = stage.fixtureApp
    let listening = Task {
      var heard: [OpenedWindow] = []
      for await window in windows where window.app == app { heard.append(window) }
      return heard
    }
    defer { listening.cancel() }
    try await action()
    try await Task.sleep(for: Self.waitForOpenings)
    listening.cancel()
    return await listening.value
  }
}
