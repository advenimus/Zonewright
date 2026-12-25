import Foundation
import ZoneModel

/// The layouts in the list.
extension RecordList {
  /// The record that keeps the order of the layouts, apart from them, so that moving one does not
  /// change it.
  private static let orderID = "layouts"

  /// Those the order names come first, as it has them, and the rest as they were written.
  var layouts: [Layout] {
    let order = values(of: .layoutOrder) { id, value in
      id == Self.orderID ? try? value.decoded(as: LayoutOrder.self).ids : nil
    }.first?.value
    let places = Dictionary(
      (order ?? []).enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: min)
    let place = { (layout: Layout) in places[layout.id.rawValue.uuidString] ?? places.count }
    // Sorting keeps those the order does not name as they were.
    return savedLayouts.sorted { place($0) < place($1) }
  }

  private var savedLayouts: [Layout] {
    values(of: .layout) { id, value in
      UUID(uuidString: id).flatMap { id in
        try? value.decoded(as: LayoutValue.self).layout(id: LayoutID(rawValue: id))
      }
    }.map(\.value)
  }

  /// Adds the starting layouts when there is no layout, but for those that were deleted. When that
  /// is all of them it adds a replacement.
  mutating func addStartingLayoutsIfNone(
    _ starting: [Layout], _ stamp: Stamp
  ) throws(LibraryError) {
    guard savedLayouts.isEmpty else { return }
    let deleted = Set(
      deletedIDs(of: .layout).compactMap(UUID.init(uuidString:)).map(LayoutID.init(rawValue:)))
    var added = starting.filter { !deleted.contains($0.id) }
    if added.isEmpty, let replacement = Layout.replacement(without: deleted) {
      added = [replacement]
    }
    for layout in added { try put(layout, stamp) }
  }

  mutating func put(_ layout: Layout, _ stamp: Stamp) throws(LibraryError) {
    try put(LayoutValue(layout), as: .layout, id: layout.id.rawValue.uuidString, stamp)
  }

  mutating func putOrder(_ ids: [LayoutID], _ stamp: Stamp) throws(LibraryError) {
    let order = LayoutOrder(ids: ids.map(\.rawValue.uuidString))
    try put(order, as: .layoutOrder, id: Self.orderID, stamp)
  }

  mutating func putDeleteMarker(for id: LayoutID, _ stamp: Stamp) {
    putDeleteMarker(as: .layout, id: id.rawValue.uuidString, stamp)
  }
}
