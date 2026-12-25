import DesktopKit
import ZoneModel

extension DesktopContract {
  static let dimmingChecks = [
    ContractCheck(
      name: "dimming behind a window darkens those behind it, not it nor those in front",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      try await fixture.stage.raise(.fixedSize)

      let isDimmed = try await fixture.dim(behind: .normal)

      try require(isDimmed, "It says the window is not on screen.")
      try await fixture.requireDimmed(allBut: [.normal, .fixedSize])
      await fixture.desktop.dim(nil)
      try await fixture.requireDimmed(allBut: Set(FixtureWindow.allCases))
    },
    ContractCheck(
      name: "a window that comes to the front is bright, and dimming can move behind it",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      _ = try await fixture.dim(behind: .normal)

      try await fixture.stage.raise(.minimumSize)

      try await fixture.requireDimmed(allBut: [.normal, .minimumSize])
      _ = try await fixture.dim(behind: .minimumSize)
      try await fixture.requireDimmed(allBut: [.minimumSize])
      await fixture.desktop.dim(nil)
    },
    ContractCheck(
      name: "a press on a darkened window goes through to it", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.minimumSize)
      try await fixture.stage.raise(.normal)
      let behind = try await fixture.requireFrame(of: .minimumSize)
      let point = behind.point(right: behind.width - 60, down: behind.height - 60)
      let front = try await fixture.requireFrame(of: .normal)
      try require(!front.contains(point), "The window in front covers the point.")
      _ = try await fixture.dim(behind: .normal)

      let hit = await fixture.desktop.windowHit(at: point)

      await fixture.desktop.dim(nil)
      try require(hit == (try fixture.id(.minimumSize)), "The press goes elsewhere.")
    },
    ContractCheck(
      name: "a window that is off screen or closed leaves nothing darkened",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      _ = try await fixture.dim(behind: .normal)
      let id = try fixture.id(.normal)

      try await fixture.stage.hide(.normal)
      try await fixture.wait { await fixture.desktop.snapshot().windows.allSatisfy { $0.id != id } }
      let isDimmed = try await fixture.dim(behind: .normal)

      try require(!isDimmed, "It says the hidden window is on screen.")
      try await fixture.requireDimmed(allBut: Set(FixtureWindow.allCases))
    },
    ContractCheck(
      name: "the window in use is the focused one of the app in front", requiredAccess: .granted
    ) { fixture in
      let normal = try fixture.id(.normal)
      let result = await fixture.desktop.focus(normal)
      try require(result == .focused, "Giving it focus gave \(result).")

      let inUse = await fixture.desktop.windowInUse()

      try require(
        inUse == normal, "It is \(String(describing: inUse)) instead of \(normal).")
    },
  ]
}

extension Fixture {
  fileprivate func dim(behind window: FixtureWindow) async throws -> Bool {
    await desktop.dim(Dimming(window: try id(window), strength: 0.3))
  }

  /// A hidden window is not on screen, so it is not counted as darkened.
  fileprivate func requireDimmed(allBut bright: Set<FixtureWindow>) async throws {
    let expected = Set(windows.filter { !bright.contains($0.key) }.values)
    try await wait { try await stage.dimmed(among: Set(windows.values)) == expected }
    let dimmed = try await stage.dimmed(among: Set(windows.values))
    let names = windows.filter { dimmed.contains($0.value) }.keys.map(\.rawValue).sorted()
    try require(dimmed == expected, "Darkened: \(names.joined(separator: ", ")).")
  }
}
