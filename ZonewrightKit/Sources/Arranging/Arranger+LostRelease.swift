import DesktopKit

extension Arranger {
  private static let timeBetweenButtonLooks = Duration.milliseconds(250)

  /// macOS can lose a release, as when the screen locks. This does something once that has happened,
  /// unless it is cancelled first. The button must be up at two looks in a row, as a release may only
  /// be on its way.
  func onLostRelease(_ act: @escaping @MainActor (Arranger) -> Void) -> Task<Void, Never> {
    Task { [weak self, desktop] in
      var wasUp = false
      while true {
        try? await Task.sleep(for: Self.timeBetweenButtonLooks)
        let isUp = await desktop.handState()?.isButtonDown == false
        guard !Task.isCancelled, let self else { return }
        if isUp, wasUp { return act(self) }
        wasUp = isUp
      }
    }
  }
}
