import DesktopKit

extension DesktopContract {
  static let tilingChecks = [
    ContractCheck(
      name: "macOS tiling switches are on until turned off, each by itself",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.turnOnTiling()
      let before = await fixture.desktop.tilingSwitchesOn()
      try require(before == Set(TilingSwitch.allCases), "Those on are \(before).")

      await fixture.desktop.turnOffTiling([.sideEdges, .topEdge])

      let after = await fixture.desktop.tilingSwitchesOn()
      try require(after == [.optionKey], "Those still on are \(after).")
    }
  ]
}
