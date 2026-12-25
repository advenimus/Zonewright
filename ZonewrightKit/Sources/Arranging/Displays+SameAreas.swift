import DesktopKit

extension [Display] {
  /// Whether these are the same displays, each in the same place and with the same usable area.
  func haveSameAreas(as others: [Display]) -> Bool {
    count == others.count
      && allSatisfy { display in
        others.contains {
          $0.id == display.id && $0.bounds == display.bounds
            && $0.usableArea == display.usableArea
        }
      }
  }
}
