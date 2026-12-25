extension [Display] {
  private static let nameForNone = "Display"

  /// macOS can give a display an empty name, and the person has to tell it by something. Several are
  /// numbered from left to right, as displays with the same name are among the shortcuts.
  func namingTheNameless() -> [Display] {
    let nameless = filter { $0.name.allSatisfy(\.isWhitespace) }
      .sorted { ($0.bounds.x, $0.bounds.y) < ($1.bounds.x, $1.bounds.y) }
      .map(\.id)
    return map { display in
      guard let place = nameless.firstIndex(of: display.id) else { return display }
      return display.named(
        nameless.count > 1 ? "\(Self.nameForNone) \(place + 1)" : Self.nameForNone)
    }
  }
}

extension Display {
  fileprivate func named(_ name: String) -> Display {
    Display(
      id: id, name: name, bounds: bounds, usableArea: usableArea, currentSpace: currentSpace,
      spaces: spaces)
  }
}
