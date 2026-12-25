import Arranging
import Library
import Observation

/// Brings back the chosen keys for dragging a window from anywhere, and saves each new choice.
@MainActor
final class DragChordSetting: AppPart {
  private let arranger: Arranger
  private let preferences: Preferences

  init(arranger: Arranger, preferences: Preferences = Preferences()) {
    self.arranger = arranger
    self.preferences = preferences
  }

  func start() {
    arranger.dragChord = preferences.dragChord
    Task {
      for await chord in Observations({ [arranger] in arranger.dragChord }) {
        preferences.dragChord = chord
      }
    }
  }
}
