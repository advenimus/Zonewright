import DesktopKit
import ZoneModel

extension DesktopContract {
  static let resizeChecks = [
    ContractCheck(
      name: "a window resized from one side keeps its other sides", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let start = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      let fromLeft = try ScreenRect(x: area.x + 240, y: area.y + 50, width: 400, height: 400)
      let back = try ScreenRect(x: area.x + 90, y: area.y + 50, width: 550, height: 400)
      _ = try await fixture.place(.normal, at: start)

      for frame in [fromLeft, back] {
        let result = try await fixture.resizeHeld(.normal, to: frame, keeping: .right)

        try require(result == .placed, "The result is \(result).")
        try await fixture.requireFrame(of: .normal, becomes: frame)
      }
    },
    ContractCheck(
      name: "a window resized below its smallest size stops there and keeps the side it should",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let start = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 800, height: 600)
      let fromLeft = try ScreenRect(x: area.x + 440, y: area.y + 50, width: 400, height: 600)
      let keptRight = try ScreenRect(x: area.x + 140, y: area.y + 50, width: 700, height: 600)
      let fromTop = try ScreenRect(x: area.x + 140, y: area.y + 450, width: 700, height: 200)
      let keptBottom = try ScreenRect(x: area.x + 140, y: area.y + 150, width: 700, height: 500)
      _ = try await fixture.place(.minimumSize, at: start)

      let width = try await fixture.resizeHeld(.minimumSize, to: fromLeft, keeping: .right)
      try require(width == .adjusted(keptRight), "The result is \(width).")
      try await fixture.requireFrame(of: .minimumSize, becomes: keptRight)

      let height = try await fixture.resizeHeld(.minimumSize, to: fromTop, keeping: .bottom)
      try require(height == .adjusted(keptBottom), "The result is \(height).")
      try await fixture.requireFrame(of: .minimumSize, becomes: keptBottom)
    },
    ContractCheck(name: "a closed window that was resized is gone", requiredAccess: .granted) {
      fixture in
      let area = try await fixture.usableArea()
      let id = try fixture.id(.fixedSize)
      try await fixture.stage.close(.fixedSize)
      try await fixture.waitUntilClosed(id)

      let result = await fixture.desktop.resizeHeld(
        Placement(window: id, frame: area), keeping: .left)

      try require(result == .gone, "The result is \(result).")
    },
    ContractCheck(
      name: "without access a window is not resized and the app to ask for is named",
      requiredAccess: .denied
    ) { fixture in
      let before = try await fixture.requireFrame(of: .normal)
      let target = try ScreenRect(
        x: before.x, y: before.y, width: before.width + 100, height: before.height)

      let result = try await fixture.resizeHeld(.normal, to: target, keeping: .left)

      try require(result == .needsAccess(fixture.stage.fixtureApp), "The result is \(result).")
      let after = try await fixture.frame(of: .normal)
      try require(after == before, "The window changed.")
    },
  ]
}
