import Foundation
import ZoneModel

extension Library {
  /// The name each of these would be added under, in order: its own, or with a number when that is
  /// taken by a layout here or by one before it.
  public func names(forAdding added: [Layout]) -> [String] {
    layouts.names(forAdding: added)
  }

  /// Adds copies with ids of their own at the end, under the names `names(forAdding:)` gives. All
  /// are saved or none is.
  @discardableResult
  public func add(copiesOf added: [Layout]) throws(LibraryError) -> [LayoutID] {
    try changeLayouts { saved, stamp throws(LibraryError) in
      let names = saved.layouts.names(forAdding: added)
      let copies = zip(added, names).map { $0.copied(named: $1) }
      for copy in copies { try saved.put(copy, stamp) }
      // Added at one moment, so nothing else tells another Mac their order.
      if copies.count > 1 { try saved.putOrder(saved.layouts.map(\.id), stamp) }
      return copies.map(\.id)
    }
  }
}

extension [Layout] {
  fileprivate func names(forAdding added: [Layout]) -> [String] {
    var taken = Set(map(\.name))
    return added.map { layout in
      let base = layout.name.asName
      var name = base
      var number = 1
      while !taken.insert(name).inserted {
        number += 1
        name = "\(base) \(number)"
      }
      return name
    }
  }
}
