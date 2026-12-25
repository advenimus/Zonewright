import Arranging
import Library
import Observation

/// Brings back how windows snap, and saves each new choice.
@MainActor
final class SnapSettingsKeeper: AppPart {
  private let arranger: Arranger
  private let preferences: Preferences

  init(arranger: Arranger, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.preferences = preferences
  }

  func start() {
    arranger.snapSettings = preferences.snapSettings
    Task {
      for await settings in Observations({ [arranger] in arranger.snapSettings })
      where settings != preferences.snapSettings {
        preferences.snapSettings = settings
      }
    }
  }
}
