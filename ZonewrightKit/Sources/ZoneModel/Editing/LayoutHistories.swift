/// The changes made to each layout, to undo and redo them. A change is kept only once it is saved.
public struct LayoutHistories {
  private var histories: [LayoutID: EditHistory<Layout>] = [:]
  /// The zone an arrow key moved in the last change, which its repeats go on with.
  private var heldZone: ZoneID?

  public init() {}

  public func canUndo(_ layout: Layout) -> Bool { history(of: layout).canUndo }
  public func canRedo(_ layout: Layout) -> Bool { history(of: layout).canRedo }

  /// `layout` is as it is saved now, and `edited` is what it is to become. An arrow key names the
  /// zone it moves, and while it repeats on that zone, one undo takes back the whole run.
  public mutating func record<Failure: Error>(
    _ edited: Layout, after layout: Layout, holding zone: ZoneID? = nil, isRepeat: Bool = false,
    save: (Layout) throws(Failure) -> Void
  ) throws(Failure) {
    var history = history(of: layout)
    history.record(edited, continuing: isRepeat && zone == heldZone)
    try keep(history, save: save)
    heldZone = zone
  }

  public mutating func undo<Failure: Error>(
    _ layout: Layout, save: (Layout) throws(Failure) -> Void
  ) throws(Failure) {
    var history = history(of: layout)
    history.undo()
    try keep(history, save: save)
    heldZone = nil
  }

  public mutating func redo<Failure: Error>(
    _ layout: Layout, save: (Layout) throws(Failure) -> Void
  ) throws(Failure) {
    var history = history(of: layout)
    history.redo()
    try keep(history, save: save)
    heldZone = nil
  }

  /// A new name stays through undo. A history that no longer ends at the saved zones, as after a
  /// change made elsewhere, is dropped.
  private func history(of layout: Layout) -> EditHistory<Layout> {
    guard let history = histories[layout.id], history.present.zones == layout.zones else {
      return EditHistory(layout)
    }
    return history.map { $0.renamed(layout.name) }
  }

  private mutating func keep<Failure: Error>(
    _ history: EditHistory<Layout>, save: (Layout) throws(Failure) -> Void
  ) throws(Failure) {
    try save(history.present)
    histories[history.present.id] = history
  }
}
