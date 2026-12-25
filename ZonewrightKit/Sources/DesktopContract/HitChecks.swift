import DesktopKit
import ZoneModel

extension DesktopContract {
  static let hitChecks = [
    ContractCheck(
      name: "a press goes to the window in front of the others there", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.movesLate)
      let point = try await fixture.requireFrame(of: .movesLate).point(right: 100, down: 100)

      for window in [FixtureWindow.normal, .movesLate] {
        try await fixture.stage.raise(window)
        let hit = await fixture.desktop.windowHit(at: point)
        try require(hit == (try fixture.id(window)), "It misses the raised \(window) window.")
      }
    },
    ContractCheck(
      name: "a press on a floating panel goes to the panel, which is not listed",
      requiredAccess: .granted
    ) { fixture in
      let (title, panel) = try await fixture.coverNormalWindow(with: .solid)

      let hit = await fixture.desktop.windowHit(at: title)
      let isTitleArea = await fixture.desktop.isTitleArea(title, of: try fixture.id(.normal))
      let listed = await fixture.desktop.snapshot().windows.map(\.id)

      try require(hit == panel, "It goes elsewhere.")
      try require(!isTitleArea, "The title bar under the panel counts as title area.")
      try require(!listed.contains(panel), "The panel is listed.")
    },
    ContractCheck(
      name: "a press goes through a panel that lets the pointer through", requiredAccess: .granted
    ) { fixture in
      let (title, panel) = try await fixture.coverNormalWindow(with: .clickThrough)

      let hit = await fixture.desktop.windowHit(at: title)
      let isTitleArea = await fixture.desktop.isTitleArea(title, of: try fixture.id(.normal))
      let listed = await fixture.desktop.snapshot().windows.map(\.id)

      try require(hit == (try fixture.id(.normal)), "It does not reach the window.")
      try require(isTitleArea, "The title bar under the panel is not a title area.")
      try require(!listed.contains(panel), "The panel is listed.")
    },
  ]
}

extension Fixture {
  /// Returns a point in the title bar under the panel, and the panel.
  fileprivate func coverNormalWindow(
    with panel: FixturePanel
  ) async throws -> (title: ScreenPoint, panel: WindowID) {
    try await stage.raise(.normal)
    let frame = try await requireFrame(of: .normal)
    return (frame.point(right: 240, down: 14), try await stage.cover(.normal, with: panel))
  }
}
