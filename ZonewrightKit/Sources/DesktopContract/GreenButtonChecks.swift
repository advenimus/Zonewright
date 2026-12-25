import DesktopKit
import ZoneModel

/// Where the button is differs between versions of macOS, so these look for it along the title bar.
extension DesktopContract {
  static let greenButtonChecks = [
    ContractCheck(
      name: "a green button is found in a window of an app in the background",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)

      let found = try await fixture.greenButtons(along: frame)

      try require(!found.isEmpty, "No green button is found.")
      for (point, button) in found {
        try require(button.window == (try fixture.id(.normal)), "It is of another window.")
        try require(button.frame.contains(point), "It is not under the point it was found at.")
        try require(
          button.frame.width < 30 && button.frame.height < 30
            && button.frame.x + button.frame.width < frame.x + 100
            && button.frame.y + button.frame.height < frame.y + 40,
          "It is not a button at the top left: \(String(button.frame)).")
      }
      for point in [frame.point(right: 240, down: 14), frame.point(right: 240, down: 160)] {
        let button = await fixture.desktop.greenButton(at: point)
        try require(button == nil, "A green button is found away from it.")
      }
    },
    ContractCheck(
      name: "no green button is found under a floating panel, unless it lets the pointer through",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)
      let point = try await fixture.greenButtons(along: frame).first?.point
      try require(point != nil, "No green button is found.")
      guard let point else { return }

      _ = try await fixture.stage.cover(.normal, with: .clickThrough)
      let seen = await fixture.desktop.greenButton(at: point)
      _ = try await fixture.stage.cover(.normal, with: .solid)
      let covered = await fixture.desktop.greenButton(at: point)

      try require(seen != nil, "A click-through panel hides it.")
      try require(covered == nil, "It is found through a panel.")
    },
    ContractCheck(
      name: "an app that stopped responding gives no green button", requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.raise(.normal)
      let frame = try await fixture.requireFrame(of: .normal)
      let point = try await fixture.greenButtons(along: frame).first?.point
      try require(point != nil, "No green button is found.")
      guard let point else { return }

      try await fixture.stage.stopResponding()
      let button = await fixture.desktop.greenButton(at: point)

      try require(button == nil, "It is found all the same.")
    },
    ContractCheck(
      name: "no green button is found without access to the app", requiredAccess: .denied
    ) { fixture in
      let frame = try await fixture.requireFrame(of: .normal)

      let found = try await fixture.greenButtons(along: frame)

      try require(found.isEmpty, "A green button is found.")
    },
  ]
}

extension Fixture {
  /// Each point of a grid over the left of the title bar that has a green button under it.
  func greenButtons(
    along frame: ScreenRect
  ) async throws -> [(point: ScreenPoint, button: GreenButton)] {
    var found: [(point: ScreenPoint, button: GreenButton)] = []
    for down in stride(from: 8.0, through: 24, by: 8) {
      for right in stride(from: 4.0, through: 100, by: 8) {
        let point = frame.point(right: right, down: down)
        if let button = await desktop.greenButton(at: point) { found.append((point, button)) }
      }
    }
    return found
  }
}
