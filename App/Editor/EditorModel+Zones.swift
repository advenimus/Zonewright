import ZoneModel

/// The changes to the selected zone.
extension EditorModel {
  /// Changes the selected zone, if one is selected.
  private func changeSelected(_ edit: (ZoneModel.Layout, ZoneID) -> ZoneModel.Layout) {
    guard let id = selectedZone?.id else { return }
    change { edit($0, id) }
  }

  func select(_ key: ZoneSelection) {
    if let id = layout.zone(selecting: key, from: selection) { selection = id }
  }

  func addZone() {
    guard canEdit else { return }
    let zone = Zone(bounds: layout.newZoneBounds())
    change { $0.adding(zone) }
    selection = zone.id
  }

  func delete() {
    cancelDrag()
    changeSelected { $0.removingZone($1) }
    if selectedZone == nil { selection = nil }
  }

  func duplicate() {
    guard canEdit, let id = selectedZone?.id, let copy = layout.copy(ofZone: id) else { return }
    change { $0.adding(copy) }
    selection = copy.id
  }

  /// Names the zone given, which need not be on the canvas any more when a field lets go.
  func rename(_ id: ZoneID, of layout: LayoutID, to name: String) {
    change(layout) { $0.renamingZone(id, to: name) }
  }

  func renumber(to number: Int) {
    changeSelected { $0.renumberingZone($1, to: number) }
  }

  func place(at position: ZonePosition) {
    changeSelected { $0.placingZone($1, at: position) }
  }

  func canSplit(_ axis: SplitAxis) -> Bool {
    selection.map { layout.splittingZone($0, axis, rules: rules) != nil } ?? false
  }

  func split(_ axis: SplitAxis) {
    changeSelected { $0.splittingZone($1, axis, rules: rules) ?? $0 }
  }

  /// The number of the zone the selected one would join with toward an edge.
  func joinNumber(toward edge: ZoneEdges) -> Int? {
    selection.flatMap { joinNumber(of: $0, toward: edge) }
  }

  func joinNumber(of id: ZoneID, toward edge: ZoneEdges) -> Int? {
    guard let other = layout.neighbour(of: id, toward: edge) else { return nil }
    return layout.zones.firstIndex { $0.id == other.id }.map { $0 + 1 }
  }

  func join(toward edge: ZoneEdges) {
    changeSelected { $0.joiningZone($1, toward: edge) ?? $0 }
  }

  /// An arrow key on the canvas, pressed or repeating while held.
  func nudge(_ nudge: Nudge, isRepeat: Bool = false) {
    guard let id = selectedZone?.id else { return }
    let (area, rules) = (canvas.area, rules)
    change(holding: id, isRepeat: isRepeat) { $0.nudgingZone(id, nudge, in: area, rules: rules) }
  }

  /// A larger step than a nudge, for VoiceOver's actions: a grid cell with snap to grid on, and 10
  /// points without.
  func step(_ id: ZoneID, toward edge: ZoneEdges, resizes: Bool) {
    selection = id
    guard settings.snapsToGrid else {
      return nudge(Nudge(toward: edge, shift: false, command: true, option: resizes))
    }
    let sideways = edge == .left || edge == .right
    let cell = 1 / Double(sideways ? settings.columns : settings.rows)
    let distance = edge == .left || edge == .top ? -cell : cell
    let offset = FractionalOffset(x: sideways ? distance : 0, y: sideways ? 0 : distance)
    let rules = rules
    changeSelected { layout, id in
      resizes
        ? layout.resizingZone(id, sideways ? .right : .bottom, by: offset, rules: rules)
        : layout.movingZone(id, by: offset, rules: rules)
    }
  }
}
