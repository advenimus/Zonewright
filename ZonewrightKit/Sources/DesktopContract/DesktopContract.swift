import DesktopKit
import ZoneModel

/// The checks that keep the simulated desktop and real macOS the same.
public enum DesktopContract {
  public static let checks: [ContractCheck] =
    placementChecks + takeoverChecks + heldChecks + windowChecks + displayChecks + focusChecks
    + accessChecks
    + titleAreaChecks + hitChecks + resizeChecks + tilingChecks + appWindowChecks
    + heldMoveChecks + greenButtonChecks + dimmingChecks + openingChecks

  /// These need `ContractStage.pointer`, so on real macOS they run only when nobody is using it.
  public static let dragChecks: [ContractCheck] =
    pointerChecks + inputChecks + handChecks + draggedWindowChecks + grabChecks
    + greenButtonMenuChecks

  static let placementChecks = [
    ContractCheck(
      name: "a window that can take any size is placed exactly", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)

      let result = try await fixture.place(.normal, at: target)

      try require(result == .placed, "The result is \(result).")
      try await fixture.requireFrame(of: .normal, is: target)
    },
    ContractCheck(
      name: "a window with a minimum size sent to a corner keeps it and stays on screen",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let corner = try ScreenRect(
        x: area.x + area.width - 300, y: area.y + area.height - 200, width: 300, height: 200)
      let expected = try ScreenRect(
        x: area.x + area.width - 700, y: area.y + area.height - 500, width: 700, height: 500)

      let result = try await fixture.place(.minimumSize, at: corner)

      try require(result == .adjusted(expected), "The result is \(result).")
      try await fixture.requireFrame(of: .minimumSize, is: expected)
    },
    ContractCheck(
      name: "a window that keeps a larger size leaves the margin it was asked to",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let corner = try ScreenRect(
        x: area.x + area.width - 320, y: area.y + area.height - 220, width: 300, height: 200)
      let expected = try ScreenRect(
        x: area.x + area.width - 720, y: area.y + area.height - 520, width: 700, height: 500)

      let result = try await fixture.place(.minimumSize, at: corner, margin: 20)

      try require(result == .adjusted(expected), "The result is \(result).")
      try await fixture.requireFrame(of: .minimumSize, is: expected)
    },
    ContractCheck(
      name: "a window with a fixed size keeps it, in the top-left corner of a larger frame",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      let expected = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 420, height: 300)

      let result = try await fixture.place(.fixedSize, at: target)

      try require(result == .adjusted(expected), "The result is \(result).")
      try await fixture.requireFrame(of: .fixedSize, is: expected)
    },
    ContractCheck(
      name: "a window that can take any size fills the usable area", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()

      let result = try await fixture.place(.normal, at: area)

      try require(result == .placed, "The result is \(result).")
      try await fixture.requireFrame(of: .normal, is: area)
    },
    ContractCheck(
      name: "a window that moves late is reported once it is in its frame",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let target = try ScreenRect(
        x: area.x + area.width - 300, y: area.y + area.height - 200, width: 300, height: 200)

      let result = try await fixture.place(.movesLate, at: target)

      try require(result == .placed, "The result is \(result).")
      try await fixture.requireFrame(of: .movesLate, is: target)
    },
    ContractCheck(
      name: "a window that corrects its size late is reported at that size, on screen",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let corner = try ScreenRect(
        x: area.x + area.width - 300, y: area.y + area.height - 200, width: 300, height: 200)
      let expected = try ScreenRect(
        x: area.x + area.width - 700, y: area.y + area.height - 500, width: 700, height: 500)

      let result = try await fixture.place(.correctsSizeLate, at: corner)

      try require(result == .adjusted(expected), "The result is \(result).")
      try await fixture.requireFrame(of: .correctsSizeLate, is: expected)
    },
    ContractCheck(
      name: "a closed window is gone, and the others are still placed, in the order asked",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 720, height: 520)
      try await fixture.stage.close(.fixedSize)

      let results = await fixture.desktop.place([
        Placement(window: try fixture.id(.fixedSize), frame: target),
        Placement(window: try fixture.id(.normal), frame: target),
        Placement(window: try fixture.id(.minimumSize), frame: target),
      ])

      try require(results == [.gone, .placed, .placed], "The results are \(results).")
      let closed = try await fixture.frame(of: .fixedSize)
      try require(closed == nil, "The closed window is still listed.")
    },
    ContractCheck(
      name: "a window with the same frame as another is placed or refused, and the other stays",
      requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      let shared = try ScreenRect(x: area.x + 300, y: area.y + 200, width: 640, height: 420)
      let target = try ScreenRect(x: area.x + 40, y: area.y + 50, width: 600, height: 400)
      for window in [FixtureWindow.normal, .movesLate] {
        let result = try await fixture.place(window, at: shared)
        try require(result == .placed, "Setting up the \(window) window gave \(result).")
      }

      let result = try await fixture.place(.normal, at: target)

      try require([.placed, .refused].contains(result), "The result is \(result).")
      try await fixture.requireFrame(of: .movesLate, is: shared)
      try await fixture.requireFrame(of: .normal, is: result == .placed ? target : shared)
    },
    ContractCheck(
      name: "a window of an app that stopped responding is refused", requiredAccess: .granted
    ) { fixture in
      let area = try await fixture.usableArea()
      try await fixture.stage.stopResponding()

      let result = try await fixture.place(.normal, at: area)

      try require(result == .refused, "The result is \(result).")
    },
    ContractCheck(
      name: "a snapshot does not wait for an app in front that stopped responding",
      requiredAccess: .granted
    ) { fixture in
      try await fixture.stage.activate()
      try await fixture.stage.stopResponding()
      let began = ContinuousClock.now

      _ = await fixture.desktop.snapshot()

      let duration = ContinuousClock.now - began
      try require(duration < .milliseconds(500), "The snapshot took \(duration).")
    },
  ]
}
