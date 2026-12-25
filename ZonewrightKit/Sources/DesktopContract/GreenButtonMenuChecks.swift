import DesktopKit
import ZoneModel

/// macOS has a menu of its own that opens where the pointer rests on a green button.
extension DesktopContract {
  static let greenButtonMenuChecks = [
    ContractCheck(
      name: "the menu of a green button opens under a resting pointer only once not held back",
      requiredAccess: .granted
    ) { fixture in
      let button = try await fixture.greenButtonOfNormalWindow()
      try await fixture.stage.pointer.move(to: button.frame.center)
      try await fixture.holdBackMenu(of: button)
      let isShownWhileHeldBack = try await fixture.isMenuShown(within: Fixture.twiceTheMenuDelay)
      await fixture.desktop.holdBackMenu(of: nil)
      let isShownAfterwards = try await fixture.isMenuShown(within: Fixture.longestWaitForMenu)
      let found = await fixture.desktop.greenButton(at: button.frame.center)

      try require(!isShownWhileHeldBack, "The menu opened all the same.")
      try require(isShownAfterwards, "The menu does not open.")
      try require(found == nil, "The button is found while macOS shows its menu.")
    },
    clickCheck("a click", holding: []),
    clickCheck("a click with Option held", holding: .option),
    ContractCheck(
      name: "a press held on a green button whose menu is held back opens the menu",
      requiredAccess: .granted
    ) { fixture in
      let button = try await fixture.greenButtonOfNormalWindow()
      let point = button.frame.center
      let away = try await fixture.pointAwayFromGreenButton()
      try await fixture.stage.pointer.move(to: point)
      try await fixture.holdBackMenu(of: button)

      try await fixture.stage.pointer.press(at: point, holding: [])
      let isShown = try await fixture.isMenuShown(within: Fixture.longestWaitForMenu)
      try await fixture.stage.pointer.drag(to: away, holding: [])
      try await fixture.stage.pointer.release(at: away, holding: [])

      try require(isShown, "The menu does not open.")
      let clicks = try await fixture.stage.greenButtonClicks()
      try require(clicks.isEmpty, "It counts as a click.")
    },
  ]

  private static func clickCheck(_ click: String, holding keys: ModifierKeys) -> ContractCheck {
    ContractCheck(
      name: "\(click) on a green button whose menu is held back reaches it once, as it was",
      requiredAccess: .granted
    ) { fixture in
      let button = try await fixture.greenButtonOfNormalWindow()
      let point = button.frame.center
      try await fixture.stage.pointer.move(to: point)
      try await fixture.holdBackMenu(of: button)

      let heard = try await fixture.input { pointer in
        try await pointer.press(at: point, holding: keys)
        try await pointer.release(at: point, holding: keys)
      }
      try await fixture.wait { try await !fixture.stage.greenButtonClicks().isEmpty }

      let click: [InputEvent] = [
        .pointerDown(at: point, holding: keys), .pointerUp(at: point, holding: keys),
      ]
      try require(heard == click, "\(heard.count) events were heard.")
      let clicks = try await fixture.stage.greenButtonClicks()
      try require(clicks == [keys], "The button was clicked \(clicks.count) times.")
    }
  }
}

extension Fixture {
  /// macOS waits 0.7 seconds.
  fileprivate static let twiceTheMenuDelay = Duration.milliseconds(1500)
  /// The menu comes from a process that may have to start.
  fileprivate static let longestWaitForMenu = Duration.seconds(4)

  /// Clicks into the window first, as macOS opens the menu only in the one that has the keyboard.
  fileprivate func greenButtonOfNormalWindow() async throws -> GreenButton {
    await desktop.holdBackMenu(of: nil)
    try await stage.raise(.normal)
    let away = try await pointAwayFromGreenButton()
    try await stage.pointer.press(at: away, holding: [])
    try await stage.pointer.release(at: away, holding: [])
    try await wait { try await !stage.isGreenButtonMenuShown() }
    let frame = try await requireFrame(of: .normal)
    guard let found = try await greenButtons(along: frame).first else {
      throw ContractFailure(description: "No green button is found.")
    }
    return found.button
  }

  fileprivate func pointAwayFromGreenButton() async throws -> ScreenPoint {
    try await requireFrame(of: .normal).point(right: 440, down: 290)
  }

  /// Returns once a press there would no longer go straight to the button.
  fileprivate func holdBackMenu(of button: GreenButton) async throws {
    await desktop.holdBackMenu(of: button)
    try await wait { await desktop.greenButton(at: button.frame.center) == nil }
  }

  fileprivate func isMenuShown(within duration: Duration) async throws -> Bool {
    let end = ContinuousClock.now + duration
    repeat {
      if try await stage.isGreenButtonMenuShown() { return true }
      try await Task.sleep(for: .milliseconds(10))
    } while .now < end
    return false
  }
}
