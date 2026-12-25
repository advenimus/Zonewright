private enum Key {
  static let showsDockIcon = "showsDockIcon"
  static let appearance = "appearance"
  static let accent = "accentColor"
  static let showsZoneNumbers = "showsZoneNumbers"
  static let animatesSnaps = "animatesSnaps"
  static let hasSeenTour = "hasSeenTour"
}

extension Preferences {
  /// Anything missing or damaged is as on a first launch.
  public var look: LookSettings {
    get {
      var look = LookSettings()
      look.showsDockIcon =
        defaults.object(forKey: Key.showsDockIcon) as? Bool ?? look.showsDockIcon
      look.appearance =
        defaults.string(forKey: Key.appearance).flatMap(Appearance.init) ?? look.appearance
      look.accent =
        defaults.string(forKey: Key.accent).flatMap(AccentChoice.init(stored:)) ?? look.accent
      look.showsZoneNumbers =
        defaults.object(forKey: Key.showsZoneNumbers) as? Bool ?? look.showsZoneNumbers
      look.animatesSnaps =
        defaults.object(forKey: Key.animatesSnaps) as? Bool ?? look.animatesSnaps
      return look
    }
    nonmutating set {
      defaults.set(newValue.showsDockIcon as Any, forKey: Key.showsDockIcon)
      defaults.set(newValue.appearance.rawValue as Any, forKey: Key.appearance)
      defaults.set(newValue.accent.stored as Any, forKey: Key.accent)
      defaults.set(newValue.showsZoneNumbers as Any, forKey: Key.showsZoneNumbers)
      defaults.set(newValue.animatesSnaps as Any, forKey: Key.animatesSnaps)
    }
  }

  /// Set once the tour has been shown, so that it does not come back by itself.
  public var hasSeenTour: Bool {
    get { defaults.object(forKey: Key.hasSeenTour) as? Bool ?? false }
    nonmutating set { defaults.set(newValue as Any, forKey: Key.hasSeenTour) }
  }
}
