import ZoneModel

private enum Key {
  static let snapKey = "snapKey"
  static let spanKey = "spanKey"
  static let snapsAtEdges = "snapsAtEdges"
  static let restoresSize = "restoresSizeOnUnsnap"
  static let showsDividers = "showsDividers"
  static let highlightOpacity = "zoneHighlightOpacity"
  static let gap = "gap"
  static let margin = "margin"
  static let ticks = "ticksOnNewTarget"
}

extension Preferences {
  /// Anything missing or damaged is as on a first launch.
  public var snapSettings: SnapSettings {
    get {
      var settings = SnapSettings()
      if let snap = key(Key.snapKey), let span = key(Key.spanKey), snap != span {
        settings.snapKey = snap
        settings.spanKey = span
      }
      settings.snapsAtEdges = value(Key.snapsAtEdges) ?? settings.snapsAtEdges
      settings.restoresSize = value(Key.restoresSize) ?? settings.restoresSize
      settings.showsDividers = value(Key.showsDividers) ?? settings.showsDividers
      settings.highlightOpacity = value(Key.highlightOpacity) ?? settings.highlightOpacity
      settings.spacing = Spacing(gap: value(Key.gap) ?? 0, margin: value(Key.margin) ?? 0)
      settings.ticks = value(Key.ticks) ?? settings.ticks
      return settings
    }
    nonmutating set {
      save(newValue.snapKey.rawValue, Key.snapKey)
      save(newValue.spanKey.rawValue, Key.spanKey)
      save(newValue.snapsAtEdges, Key.snapsAtEdges)
      save(newValue.restoresSize, Key.restoresSize)
      save(newValue.showsDividers, Key.showsDividers)
      save(newValue.highlightOpacity, Key.highlightOpacity)
      save(newValue.spacing.gap, Key.gap)
      save(newValue.spacing.margin, Key.margin)
      save(newValue.ticks, Key.ticks)
    }
  }

  private func key(_ name: String) -> DragKey? {
    value(name).flatMap(DragKey.init)
  }

  private func value<Value>(_ name: String) -> Value? {
    defaults.object(forKey: name) as? Value
  }

  private func save(_ value: Any, _ name: String) {
    defaults.set(value, forKey: name)
  }
}
