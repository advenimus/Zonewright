import DesktopKit

extension Arranger {
  /// macOS does not tell of every change of focus without access to each app, so it is looked for
  /// this often while the person is pressing things. Clicks and changes of app, Space and display are
  /// looked at straight away.
  private static let timeBetweenFocusLooks = Duration.milliseconds(100)
  /// Otherwise it is looked for this often, as each look asks the app in front.
  private static let longestTimeBetweenFocusLooks = Duration.seconds(1)
  /// How long after a press an app may still be changing its focus.
  private static let timeForFocusToFollow = Duration.seconds(2)
  /// From then on Zonewright rests too.
  private static let timeUntilIdle = Duration.seconds(60)

  func toggleFocusMode() -> Outcome {
    focusMode.isOn.toggle()
    return .done
  }

  /// Starts the looking afresh, so that a change shows at once. With Focus Mode off it takes the
  /// dimming away.
  func followFocus() {
    let earlier = focus.looks
    earlier?.cancel()
    let isOn = focusMode.isOn
    focus.looks = Task { [weak self, desktop] in
      // One at a time, so that an older answer never lands after a newer one.
      await earlier?.value
      guard isOn else {
        await desktop.dim(nil)
        self?.focus.window = nil
        return
      }
      while !Task.isCancelled, await self?.dimAroundWindowInUse() != nil {
        await self?.waitUntilFocusMayHaveChanged()
      }
    }
  }

  private func waitUntilFocusMayHaveChanged() async {
    let next = ContinuousClock.now + Self.longestTimeBetweenFocusLooks
    var idleTime = await desktop.handState()?.timeSinceLastPress
    repeat {
      let isIdle = idleTime.map { $0 > Self.timeUntilIdle } ?? true
      try? await Task.sleep(
        for: isIdle ? Self.longestTimeBetweenFocusLooks : Self.timeBetweenFocusLooks)
      idleTime = await desktop.handState()?.timeSinceLastPress
      if let idleTime, idleTime < Self.timeForFocusToFollow { return }
    } while !Task.isCancelled && .now < next
  }

  func lookForFocusChange() {
    if focusMode.isOn { followFocus() }
  }

  /// With nothing in use, as on a click on the desktop, the last window stays bright.
  private func dimAroundWindowInUse() async {
    let window = await desktop.windowInUse() ?? panel?.window?.id ?? focus.window
    guard !Task.isCancelled, let window else { return }
    let isDimmed = await desktop.dim(Dimming(window: window, strength: focusMode.strength))
    focus.window = isDimmed ? window : nil
  }
}
