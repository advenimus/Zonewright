import DesktopKit
import ZoneModel

extension DesktopContract {
  static let heldChecks = [
    ContractCheck(
      name: "a held window takes the frame it is given", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)

      let result = try await fixture.placeHeld(.normal, at: target)

      try require(result == .placed, "The result is \(result).")
      try await fixture.requireFrame(of: .normal, becomes: target)
    },
    ContractCheck(
      name: "a held window with a fixed size is moved and keeps it", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      let expected = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 420, height: 300)

      let result = try await fixture.placeHeld(.fixedSize, at: target)

      try require(result == .adjusted(expected), "The result is \(result).")
      try await fixture.requireFrame(of: .fixedSize, becomes: expected)
    },
    ContractCheck(
      name: "a held window that sticks out is left there, as it is still being dragged",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let corner = try ScreenRect(
        x: area.x + area.width - 300, y: area.y + 50, width: 300, height: 200)
      let expected = try ScreenRect(x: corner.x, y: corner.y, width: 700, height: 500)

      let result = try await fixture.placeHeld(.minimumSize, at: corner)

      try require(result == .adjusted(expected), "The result is \(result).")
      try await fixture.requireFrame(of: .minimumSize, becomes: expected)
    },
    ContractCheck(name: "a closed window that was held is gone", requiredAccess: .granted) {
      fixture in
      let area = try await fixture.usableArea()
      let id = try fixture.id(.fixedSize)
      try await fixture.stage.close(.fixedSize)
      try await fixture.waitUntilClosed(id)

      let result = await fixture.desktop.placeHeld(Placement(window: id, frame: area))

      try require(result == .gone, "The result is \(result).")
    },
    ContractCheck(
      name: "without access a held window is not moved and the app to ask for is named",
      requiredAccess: .denied
    ) { fixture in
      let area = try await fixture.usableArea()
      let before = try await fixture.frame(of: .normal)
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)

      let result = try await fixture.placeHeld(.normal, at: target)

      try require(result == .needsAccess(fixture.stage.fixtureApp), "The result is \(result).")
      let after = try await fixture.frame(of: .normal)
      try require(after == before, "The window moved.")
    },
  ]
}
