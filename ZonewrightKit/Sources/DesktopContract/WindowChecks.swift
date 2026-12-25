import DesktopKit
import ZoneModel

extension DesktopContract {
  static let windowChecks = [
    ContractCheck(
      name: "a window taken off screen is not listed but is still open", requiredAccess: .granted
    ) { fixture in
      let id = try fixture.id(.normal)
      try await fixture.stage.hide(.normal)

      let listed = try await fixture.frame(of: .normal)
      let open = await fixture.desktop.openWindows(among: [id])

      try require(listed == nil, "The hidden window is still listed.")
      try require(open == [id], "The hidden window does not count as open.")
    },
    ContractCheck(
      name: "a closed window stops counting as open, and the others still do",
      requiredAccess: .granted
    ) { fixture in
      let closed = try fixture.id(.fixedSize)
      let kept = try fixture.id(.normal)
      try await fixture.stage.close(.fixedSize)

      try await fixture.wait {
        await !fixture.desktop.openWindows(among: [closed]).contains(closed)
      }

      let open = await fixture.desktop.openWindows(among: [closed, kept])
      try require(open == [kept], "The open windows are \(open).")
    },
    ContractCheck(
      name: "the frame of a window is the one listed, and can still be read once it is off screen",
      requiredAccess: .granted
    ) { fixture in
      let id = try fixture.id(.normal)
      let listed = try await fixture.frame(of: .normal)

      let shown = await fixture.desktop.frame(of: id)
      try await fixture.stage.hide(.normal)
      let hidden = await fixture.desktop.frame(of: id)

      try require(listed != nil && shown == listed, "The frame differs from the one listed.")
      try require(hidden == listed, "The hidden window has another frame, or none.")
    },
    ContractCheck(name: "a closed window has no frame", requiredAccess: .granted) { fixture in
      let id = try fixture.id(.fixedSize)
      try await fixture.stage.close(.fixedSize)
      try await fixture.waitUntilClosed(id)

      let frame = await fixture.desktop.frame(of: id)
      try require(frame == nil, "The closed window still has a frame.")
    },
  ]
}
