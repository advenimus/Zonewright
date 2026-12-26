import DesktopKit
import Library
import ZoneModel

extension Arranger {
  /// The layout in use on a display: that of the Space it shows, or else its own. Nil in full screen.
  /// Everything that needs zones asks here.
  public func layout(for display: Display) -> Layout? {
    guard !display.isFullScreen else { return nil }
    return ownLayout(on: display) ?? library.layout(for: display.id)
  }

  /// As `layout(for:)`, but in full screen it is the one the display goes back to.
  public func layoutOutsideFullScreen(on display: Display) -> Layout {
    layout(for: display) ?? library.layout(for: display.id)
  }

  /// The Space a display shows, when that has a layout of its own. Then a choice made for the display
  /// does not change the zones there.
  public func spaceWithOwnLayout(on display: Display) -> SpaceID? {
    currentSpace(of: display).flatMap {
      library.ownLayout(of: $0, on: display.id) == nil ? nil : $0
    }
  }

  /// How many Spaces lose their own layout when this one is deleted. The choices are kept while they
  /// do not count, so this includes them: while layouts of Spaces are off, and on displays that are not
  /// connected. A Space known to be gone is left out, and so are all when Spaces cannot be read.
  public func spacesLosing(_ layout: LayoutID) -> Int {
    guard canReadSpaces else { return 0 }
    return library.displaysBySpace(choosing: layout).count { space, chosenOn in
      chosenOn.contains { id in
        guard let display = displays.first(where: { $0.id == id }) else { return true }
        return display.spaces.contains { $0.id == space }
      }
    }
  }

  /// Whether macOS tells which Spaces there are.
  public var canReadSpaces: Bool {
    displays.contains { $0.currentSpace != nil }
  }

  /// The Spaces of a display that can have a layout of their own, in the order of Mission Control.
  /// Empty when Spaces cannot be read or their layouts are off.
  public func spaces(of display: Display) -> [SpaceID] {
    guard usesSpaceLayouts else { return [] }
    return display.spaces.filter { !$0.isFullScreen }.map(\.id)
  }

  /// What the person can tell a Space by. They are numbered on each display, from the left in Mission
  /// Control.
  public func name(of space: SpaceID, on display: Display) -> String {
    let number = (spaces(of: display).firstIndex(of: space) ?? 0) + 1
    return displays.count > 1 ? "Space \(number) on \(display.name)" : "Space \(number)"
  }

  /// The Space a display shows, when it can have a layout of its own.
  public func currentSpace(of display: Display) -> SpaceID? {
    spaces(of: display).first { $0 == display.currentSpace }
  }

  private func ownLayout(on display: Display) -> Layout? {
    currentSpace(of: display).flatMap { library.ownLayout(of: $0, on: display.id) }
  }

  func switchLayout(
    to layout: LayoutID?, of space: SpaceID, on displayID: DisplayID
  ) async -> Outcome {
    await refreshDisplays()
    guard let display = displays.first(where: { $0.id == displayID }) else {
      return .nothingToDo(.noSuchDisplay)
    }
    guard let known = display.spaces.first(where: { $0.id == space }) else {
      return .nothingToDo(.noSuchSpace)
    }
    guard !known.isFullScreen else { return .nothingToDo(.fullScreenSpace) }
    return save { () throws(LibraryError) in
      try library.assign(layout, to: space, on: displayID)
    }
  }

  func switchWholeDisplay(to layout: LayoutID, on displayID: DisplayID) async -> Outcome {
    await refreshDisplays()
    guard let display = displays.first(where: { $0.id == displayID }) else {
      return .nothingToDo(.noSuchDisplay)
    }
    let space = spaceWithOwnLayout(on: display)
    return save { () throws(LibraryError) in
      try library.assign(layout, to: displayID, clearing: space)
    }
  }

  /// Changes whichever choice counts on the display now, so that the zones there do change.
  func switchLayoutInUse(to layout: LayoutID, on display: Display) -> Outcome {
    let outcome = save { () throws(LibraryError) in
      if let space = spaceWithOwnLayout(on: display) {
        try library.assign(layout, to: space, on: display.id)
      } else {
        try library.assign(layout, to: display.id)
      }
    }
    if outcome == .done { nameLayout(on: display) }
    return outcome
  }

  /// Not on the display the open panel shows, as the panel shows the choice itself.
  private func nameLayout(on display: Display) {
    guard showsLayoutNames, panelDisplay?.id != display.id, let shown = layout(for: display) else {
      return
    }
    onLayoutToName(display, shown)
  }

  /// Takes on the Spaces that displays have turned to since `earlier`.
  func followSpaces(from earlier: [Display]) {
    let turned = displays.compactMap { display in
      earlier.first { $0.id == display.id && $0.currentSpace != display.currentSpace }
        .map { (from: $0, to: display) }
    }
    guard !turned.isEmpty else { return }
    drag?.use(on: turned.map(\.to)) { layout(for: $0) }
    showDrag()
    for (before, now) in turned {
      // Between two Spaces that use the display's layout there is no news to tell.
      let hasNews = showsLayoutNames && (ownLayout(on: before) ?? ownLayout(on: now)) != nil
      onLayoutToName(now, hasNews ? layout(for: now) : nil)
    }
  }
}
