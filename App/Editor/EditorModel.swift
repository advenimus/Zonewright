import Arranging
import DesktopKit
import Library
import Observation
import ZoneModel

/// What the editor shows and what it does to the layouts. Every change is saved as it is made.
@MainActor
@Observable
final class EditorModel {
  /// No edit on the canvas makes a zone narrower or lower than this many points of the display.
  private static let smallestZone = 40.0

  let arranger: Arranger
  let shortcuts: ShortcutKeys
  var library: Library { arranger.library }

  private(set) var layoutID: LayoutID
  var selection: ZoneID?
  var canvasChoice: CanvasChoice?
  var sheet: EditorSheet?
  /// The layout whose new name is asked for, and what is typed so far.
  var renaming: ZoneModel.Layout?
  var newName = ""
  /// The layout that is deleted once the person says so.
  var deleting: ZoneModel.Layout?
  var settings = EditorSettings() {
    didSet { settings.save() }
  }
  /// The last thing that went wrong, to be shown once.
  var failure: String?
  var drag: ZoneDrag?
  /// Something that was done with nothing to show for it, said for a moment.
  var confirmation: Confirmation?

  /// The changes to each layout since the editor was made.
  private var histories = LayoutHistories()

  /// It opens at the layout of the first display.
  init(arranger: Arranger, shortcuts: ShortcutKeys) {
    self.arranger = arranger
    self.shortcuts = shortcuts
    let library = arranger.library
    layoutID =
      (arranger.displays.first.map(arranger.layoutOutsideFullScreen)
      ?? library.layouts[0]).id
  }

  var canvas: CanvasShape { CanvasShape(canvasChoice, among: arranger.displays) }

  /// The layout being edited, as saved. One deleted elsewhere gives way to the first.
  var layout: ZoneModel.Layout {
    library.layouts.first { $0.id == layoutID } ?? library.layouts[0]
  }

  /// What the canvas draws, which during a drag is not yet saved.
  var shown: ZoneModel.Layout { drag?.applied(to: layout) ?? layout }

  var canEdit: Bool { !library.isReadOnly }

  var selectedZone: Zone? { shown.zones.first { $0.id == selection } }

  /// The selected zone's number, or nil when none is selected.
  var selectedNumber: Int? {
    shown.zones.firstIndex { $0.id == selection }.map { $0 + 1 }
  }

  var rules: EditRules {
    EditRules(
      minimum: FractionalSize(
        width: Self.smallestZone / canvas.width, height: Self.smallestZone / canvas.height),
      grid: settings.snapsToGrid
        ? SnapGrid(columns: settings.columns, rows: settings.rows) : nil)
  }

  func open(_ id: LayoutID) {
    guard id != layoutID else { return }
    layoutID = id
    selection = nil
    drag = nil
  }

  // MARK: Changes

  /// Makes a change to the layout on the canvas, or to the one named, keeps it for undo and saves
  /// it.
  func change(
    _ id: LayoutID? = nil, holding zone: ZoneID? = nil, isRepeat: Bool = false,
    _ edit: (ZoneModel.Layout) -> ZoneModel.Layout
  ) {
    guard canEdit, let layout = library.layouts.first(where: { $0.id == id ?? self.layout.id })
    else { return }
    let edited = edit(layout)
    attempt { () throws(LibraryError) in
      try histories.record(
        edited, after: layout, holding: zone, isRepeat: isRepeat, save: save)
    }
  }

  var canUndo: Bool { canEdit && histories.canUndo(layout) }
  var canRedo: Bool { canEdit && histories.canRedo(layout) }

  func undo() {
    guard canUndo else { return }
    cancelDrag()
    attempt { () throws(LibraryError) in try histories.undo(layout, save: save) }
  }

  func redo() {
    guard canRedo else { return }
    cancelDrag()
    attempt { () throws(LibraryError) in try histories.redo(layout, save: save) }
  }

  private func save(_ layout: ZoneModel.Layout) throws(LibraryError) {
    try library.update(layout)
  }

  func attempt(_ work: () throws(LibraryError) -> Void) {
    do {
      try work()
    } catch {
      failure = LayoutsText.message(for: error)
    }
  }
}
