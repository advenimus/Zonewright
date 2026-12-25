import Arranging
import Library
import Observation

/// Brings back whether holding the snap key shows the zones, and saves each change.
@MainActor
final class HoldPreviewSetting: AppPart {
  private let arranger: Arranger
  private let preferences: Preferences

  init(arranger: Arranger, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.preferences = preferences
  }

  func start() {
    arranger.holdPreview = preferences.holdPreview
    Task {
      for await holdPreview in Observations({ [arranger] in arranger.holdPreview }) {
        preferences.holdPreview = holdPreview
      }
    }
  }
}
