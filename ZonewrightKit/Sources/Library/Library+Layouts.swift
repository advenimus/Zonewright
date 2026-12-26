import Foundation
import ZoneModel

extension Library {
  public func add(_ layout: Layout) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in try saved.put(layout, stamp) }
  }

  /// Saves a changed layout. One that was deleted meanwhile is not brought back.
  public func update(_ layout: Layout) throws(LibraryError) {
    let original = try layouts.with(layout.id)
    guard original != layout else { return }
    try changeLayouts { saved, stamp throws(LibraryError) in
      let current = try saved.layouts.with(layout.id)
      // Another copy may have changed the part that this edit left alone.
      let name = layout.name == original.name ? current.name : layout.name
      let updated = (layout.zones == original.zones ? current : layout).renamed(name)
      guard updated != current else { return }
      try saved.put(updated, stamp)
    }
  }

  /// Adds a copy whose zones have ids of their own, and returns its id.
  @discardableResult
  public func duplicate(_ id: LayoutID) throws(LibraryError) -> LayoutID {
    try changeLayouts { saved, stamp throws(LibraryError) in
      let layouts = saved.layouts
      let original = try layouts.with(id)
      let copy = original.copied(named: layouts.unusedName(copying: original.name))
      try saved.put(copy, stamp)
      if saved.autoFillLayouts.contains(id) { try saved.put(autoFill: true, for: copy.id, stamp) }
      return copy.id
    }
  }

  public func rename(_ id: LayoutID, to name: String) throws(LibraryError) {
    let name = name.asName
    try changeLayouts { saved, stamp throws(LibraryError) in
      let layout = try saved.layouts.with(id)
      guard !name.isEmpty else { throw .emptyName }
      try saved.put(layout.renamed(name), stamp)
    }
  }

  /// Puts a layout at a place in the order, counting from 0.
  public func move(_ id: LayoutID, to place: Int) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      let layouts = saved.layouts
      _ = try layouts.with(id)
      var ids = layouts.map(\.id).filter { $0 != id }
      ids.insert(id, at: min(max(place, 0), ids.count))
      try saved.putOrder(ids, stamp)
    }
  }

  /// A display or Space that used it keeps pointing to it, as if it had chosen none. So does an app
  /// rule for one of its zones.
  public func delete(_ id: LayoutID) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      let layouts = saved.layouts
      _ = try layouts.with(id)
      guard layouts.count > 1 else { throw .lastLayout }
      saved.putDeleteMarker(for: id, stamp)
      if saved.autoFillLayouts.contains(id) { try saved.put(autoFill: false, for: id, stamp) }
    }
  }
}

extension [Layout] {
  fileprivate func with(_ id: LayoutID) throws(LibraryError) -> Layout {
    guard let layout = first(where: { $0.id == id }) else { throw .noSuchLayout }
    return layout
  }

  fileprivate func unusedName(copying name: String) -> String {
    let taken = Set(map(\.name))
    var copy = "\(name) copy"
    var number = 1
    while taken.contains(copy) {
      number += 1
      copy = "\(name) copy \(number)"
    }
    return copy
  }
}
