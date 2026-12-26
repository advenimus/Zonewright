import ZoneModel

extension Library {
  public func rule(for app: AppID) -> AppRule? {
    appRules.first { $0.app == app }
  }

  /// Whether a rule says to leave the app's windows alone. No rule is for an app without a bundle
  /// identifier.
  public func ignores(_ app: AppID?) -> Bool {
    app.flatMap(rule)?.action == .ignore
  }

  public var ignoredApps: Set<AppID> {
    Set(appRules.filter { $0.action == .ignore }.map(\.app))
  }

  /// Takes the place of the app's earlier rule.
  public func save(_ rule: AppRule) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      if case .place(let zone, _) = rule.action, saved.layouts.withZone(zone) == nil {
        throw .noSuchZone
      }
      guard !saved.appRules.contains(rule) else { return }
      try saved.put(rule, stamp)
    }
  }

  public func deleteRule(for app: AppID) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      guard saved.appRules.contains(where: { $0.app == app }) else { return }
      saved.putDeleteMarker(forRuleOf: app, stamp)
    }
  }

  /// Whether the zone a rule places windows in is no longer there. The rule stays, inactive. As for a
  /// display, none is called lost in a read-only library.
  public func hasLostZone(_ rule: AppRule) -> Bool {
    guard case .place(let zone, _) = rule.action else { return false }
    return !isReadOnly && self.zone(zone) == nil
  }

  public func rules(placingIn layout: Layout) -> [AppRule] {
    appRules.filter { rule in
      guard case .place(let zone, _) = rule.action else { return false }
      return layout.zones.contains { $0.id == zone }
    }
  }

  public func zone(_ id: ZoneID) -> Zone? {
    layout(with: id)?.zones.first { $0.id == id }
  }

  public func layout(with zone: ZoneID) -> Layout? {
    layouts.withZone(zone)
  }

  /// Whether any rule or layout has a place for new windows.
  public var placesNewWindows: Bool {
    !autoFillLayouts.isEmpty
      || appRules.contains { if case .place = $0.action { true } else { false } }
  }

  /// Whether a new window goes into the first empty zone where this layout is in use. Off until it is
  /// turned on.
  public func fillsEmptyZones(_ layout: LayoutID) -> Bool {
    autoFillLayouts.contains(layout)
  }

  public func setFillsEmptyZones(_ isOn: Bool, for id: LayoutID) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      guard saved.layouts.contains(where: { $0.id == id }) else { throw .noSuchLayout }
      guard saved.autoFillLayouts.contains(id) != isOn else { return }
      try saved.put(autoFill: isOn, for: id, stamp)
    }
  }
}

extension [Layout] {
  fileprivate func withZone(_ zone: ZoneID) -> Layout? {
    first { $0.zones.contains { $0.id == zone } }
  }
}
