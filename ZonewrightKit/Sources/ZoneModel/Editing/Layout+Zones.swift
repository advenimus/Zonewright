extension Layout {
  /// The same layout with one zone changed. Unchanged when it has no such zone.
  func changingZone(_ id: ZoneID, _ change: (Zone) -> Zone) -> Layout {
    replacingZones(zones.map { $0.id == id ? change($0) : $0 })
  }

  /// The callers keep the ids of the zones apart.
  func replacingZones(_ zones: [Zone]) -> Layout {
    Layout(checked: self.id, name: name, zones: zones)
  }
}

extension Zone {
  func with(bounds: FractionalRect) -> Zone {
    Zone(id: id, name: name, bounds: bounds)
  }
}
