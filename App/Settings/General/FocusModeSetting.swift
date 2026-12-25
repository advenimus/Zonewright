import Arranging
import Library
import Observation

/// Brings back Focus Mode and how much it dims, and saves each change.
@MainActor
final class FocusModeSetting: AppPart {
  private let arranger: Arranger
  private let preferences: Preferences

  init(arranger: Arranger, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.preferences = preferences
  }

  func start() {
    arranger.focusMode = preferences.focusMode
    Task {
      for await focusMode in Observations({ [arranger] in arranger.focusMode }) {
        preferences.focusMode = focusMode
      }
    }
  }
}
