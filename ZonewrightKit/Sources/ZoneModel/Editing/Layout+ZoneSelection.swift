/// A key that moves the selection among a layout's zones.
public enum ZoneSelection: Hashable, Sendable {
  case number(Int)
  case next
  case previous
}

extension Layout {
  /// The zone the key selects, or nil when there is none for it.
  public func zone(selecting selection: ZoneSelection, from current: ZoneID?) -> ZoneID? {
    let ids = zones.map(\.id)
    let index = current.flatMap(ids.firstIndex)
    switch selection {
    case .number(let number):
      return number >= 1 && number <= ids.count ? ids[number - 1] : nil
    case .next:
      guard let index else { return ids.first }
      return ids[(index + 1) % ids.count]
    case .previous:
      guard let index else { return ids.last }
      return ids[(index + ids.count - 1) % ids.count]
    }
  }
}
