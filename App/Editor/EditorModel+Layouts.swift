import Arranging
import DesktopKit
import Library
import ZoneModel

/// What the editor does with whole layouts.
extension EditorModel {
  /// There is always one left.
  var canDeleteLayouts: Bool { canEdit && library.layouts.count > 1 }

  /// Adds a layout under the name, or the name with a number when it is taken, and opens it.
  func makeLayout(named name: String, zones: [Zone]) throws(LibraryError) {
    let layout: ZoneModel.Layout
    do {
      layout = try ZoneModel.Layout(name: name, zones: zones)
    } catch {
      preconditionFailure("New zones cannot repeat one: \(error)")
    }
    if let added = try library.add(copiesOf: [layout]).first { open(added) }
  }

  /// The same, but says itself what went wrong. Returns whether there is a new layout.
  func addLayout(named name: String, zones: [Zone]) -> Bool {
    do throws(LibraryError) {
      try makeLayout(named: name, zones: zones)
      return true
    } catch {
      failure = LayoutsText.message(for: error)
      return false
    }
  }

  /// Adds a copy of a template, and has the display use it.
  func use(_ template: LayoutTemplate, on display: Display?) {
    guard addLayout(named: template.name, zones: template.zones()) else { return }
    say(LayoutsText.added(layout.name))
    if let display { use(layout.id, on: display) }
  }

  /// Gives a layout another place in the order, counting from 0.
  func moveLayout(_ id: LayoutID, to place: Int) {
    attempt { () throws(LibraryError) in try library.move(id, to: place) }
  }

  /// Makes a layout of the windows on a display. Returns what to tell the person when that did not
  /// go.
  func addLayoutFromWindows(on display: DisplayID) async -> String? {
    let zones: [Zone]
    do throws(WindowZonesError) {
      zones = try await arranger.zonesFromWindows(on: display)
    } catch {
      return EditorText.message(for: error)
    }
    do throws(LibraryError) {
      try makeLayout(named: "My windows", zones: zones)
    } catch {
      return LayoutsText.message(for: error)
    }
    canvasChoice = .display(display)
    return nil
  }

  func duplicateLayout(_ id: LayoutID) {
    attempt { () throws(LibraryError) in open(try library.duplicate(id)) }
  }

  func askForName(of layout: ZoneModel.Layout) {
    newName = layout.name
    renaming = layout
  }

  /// Names the layout given, which need not be the one on the canvas any more. A blank name is not
  /// taken: the layout keeps its own.
  func renameLayout(_ id: LayoutID, to name: String) {
    guard !name.asName.isEmpty, let layout = library.layouts.first(where: { $0.id == id }),
      name != layout.name
    else { return }
    attempt { () throws(LibraryError) in try library.rename(id, to: name) }
  }

  /// Like a new name, this is no change of the zones, so undo leaves it.
  func setFillsEmptyZones(_ isOn: Bool, for id: LayoutID) {
    attempt { () throws(LibraryError) in try library.setFillsEmptyZones(isOn, for: id) }
  }

  /// The one on the canvas gives way to the first that is left.
  func deleteLayout(_ id: LayoutID) {
    let isOpen = id == layout.id
    attempt { () throws(LibraryError) in
      try library.delete(id)
      if isOpen { open(library.layouts[0].id) }
    }
  }

  func isUsed(on display: Display) -> Bool {
    arranger.layoutOutsideFullScreen(on: display).id == layout.id
  }

  /// Whether the Space the display shows has a layout of its own, so that `use` is about that Space.
  func usesSpaceLayout(on display: Display) -> Bool {
    arranger.spaceWithOwnLayout(on: display) != nil
  }

  /// Changes the choice that counts on the display now, so that its zones do change.
  func use(_ id: LayoutID, on display: Display) {
    let command =
      arranger.spaceWithOwnLayout(on: display).map {
        Command.switchSpaceLayout(id, $0, display.id)
      } ?? .switchLayout(id, display.id)
    Task { report(await arranger.perform(command), of: "Use layout on display") }
  }

  /// Gives a Space the layout for its own.
  func use(_ id: LayoutID, in space: SpaceID, on display: Display) {
    let command = Command.switchSpaceLayout(id, space, display.id)
    Task { report(await arranger.perform(command), of: "Use layout in Space") }
  }

  /// Gives a display the layout, and the Space that shows there too, which gives up its own.
  func useForWholeDisplay(_ id: LayoutID, on display: Display) {
    let command = Command.switchWholeDisplay(id, display.id)
    Task { report(await arranger.perform(command), of: "Use layout for whole display") }
  }

  /// Shows the zones on the real display for a moment.
  func preview(on display: Display) {
    let id = layout.id
    Task { report(await arranger.preview(id, on: display.id), of: "Preview layout") }
  }

  /// `name` must not hold a layout's or a display's name.
  private func report(_ outcome: Outcome, of name: String) {
    guard outcome != .done else { return }
    Log.commands.info("\(name, privacy: .public) did not happen.")
    failure =
      DisplaysText.failure(of: outcome)
      ?? "That did not work. The display may have been disconnected."
  }
}
