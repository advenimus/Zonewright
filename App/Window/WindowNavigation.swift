import Library
import Observation

/// Where the window is, kept from one launch to the next, and what is typed in its search.
@MainActor
@Observable
final class WindowNavigation {
  private let preferences: Preferences

  var place: WindowPlace {
    didSet {
      if (place.page, place.section) != (oldValue.page, oldValue.section) {
        preferences.windowPlace = place
      }
    }
  }
  var query = ""

  init(preferences: Preferences = Preferences()) {
    self.preferences = preferences
    place = preferences.windowPlace
  }
}
