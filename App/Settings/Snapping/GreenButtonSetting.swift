import Arranging
import Library
import Observation

/// Brings back whether the green button offers zones, and saves each change.
@MainActor
final class GreenButtonSetting: AppPart {
  private let arranger: Arranger
  private let preferences: Preferences

  init(arranger: Arranger, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.preferences = preferences
  }

  func start() {
    arranger.offersZonesOnGreenButton = preferences.offersZonesOnGreenButton
    Task {
      for await isOn in Observations({ [arranger] in arranger.offersZonesOnGreenButton }) {
        preferences.offersZonesOnGreenButton = isOn
      }
    }
  }
}
