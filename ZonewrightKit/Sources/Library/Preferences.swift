import Foundation
import ZoneModel

/// The simple settings, kept in user defaults.
@MainActor
public struct Preferences {
  private static let deviceIDKey = "deviceID"
  private static let shortcutSetKey = "defaultShortcutSet"
  private static let switchesProfilesKey = "switchesProfiles"
  private static let usesSpaceLayoutsKey = "usesSpaceLayouts"
  private static let showsLayoutNamesKey = "showsLayoutNames"
  private static let dragChordKey = "dragChord"
  private static let linkActionsKey = "linkActions"
  private static let greenButtonKey = "greenButtonPicker"
  private static let holdPreviewKey = "holdPreview"
  private static let holdPreviewDelayKey = "holdPreviewDelay"
  private static let focusModeKey = "focusMode"
  private static let focusModeStrengthKey = "focusModeStrength"
  private static let syncKey = "sync"
  private static let kindsLeftOutOfSyncKey = "kindsLeftOutOfSync"

  let defaults: UserDefaults

  public init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  /// Whether the display profile follows the displays that are connected. On until turned off.
  public var switchesProfiles: Bool {
    get { isOn(Self.switchesProfilesKey) }
    nonmutating set { defaults.set(newValue as Any, forKey: Self.switchesProfilesKey) }
  }

  /// Whether a Space can have a layout of its own. On until turned off.
  public var usesSpaceLayouts: Bool {
    get { isOn(Self.usesSpaceLayoutsKey) }
    nonmutating set { defaults.set(newValue as Any, forKey: Self.usesSpaceLayoutsKey) }
  }

  /// Whether a layout's name shows when a Space brings it. On until turned off.
  public var showsLayoutNames: Bool {
    get { isOn(Self.showsLayoutNamesKey) }
    nonmutating set { defaults.set(newValue as Any, forKey: Self.showsLayoutNamesKey) }
  }

  /// Whether a link may run an action. Off until turned on, as any web page can open a link.
  public var runsLinkActions: Bool {
    get { defaults.object(forKey: Self.linkActionsKey) as? Bool ?? false }
    nonmutating set { defaults.set(newValue as Any, forKey: Self.linkActionsKey) }
  }

  private func isOn(_ key: String) -> Bool {
    defaults.object(forKey: key) as? Bool ?? true
  }

  /// Names this Mac in the records it writes. Made on first use.
  public var deviceID: String {
    if let saved = defaults.string(forKey: Self.deviceIDKey) { return saved }
    let made = UUID().uuidString
    defaults.set(made, forKey: Self.deviceIDKey)
    return made
  }

  /// Kept on this Mac, as VoiceOver is used per Mac.
  public var defaultShortcutSet: DefaultShortcutSet {
    get {
      defaults.string(forKey: Self.shortcutSetKey).flatMap(DefaultShortcutSet.init)
        ?? .controlOption
    }
    nonmutating set { defaults.set(newValue.rawValue, forKey: Self.shortcutSetKey) }
  }

  /// The keys that let windows be dragged by any part, or nil when that is off.
  public var dragChord: DragChord? {
    get { defaults.string(forKey: Self.dragChordKey).flatMap(DragChord.init) }
    nonmutating set { defaults.set(newValue?.rawValue, forKey: Self.dragChordKey) }
  }

  /// Whether resting on a window's green button offers zones. On until it is turned off.
  public var offersZonesOnGreenButton: Bool {
    get { defaults.object(forKey: Self.greenButtonKey) as? Bool ?? true }
    nonmutating set { defaults.set(newValue, forKey: Self.greenButtonKey) }
  }

  /// Off until it is turned on.
  public var holdPreview: HoldPreview {
    get {
      var value = HoldPreview()
      value.isOn = defaults.object(forKey: Self.holdPreviewKey) as? Bool ?? value.isOn
      value.delay = defaults.object(forKey: Self.holdPreviewDelayKey) as? Double ?? value.delay
      return value
    }
    nonmutating set {
      defaults.set(newValue.isOn, forKey: Self.holdPreviewKey)
      defaults.set(newValue.delay, forKey: Self.holdPreviewDelayKey)
    }
  }

  public var focusMode: FocusMode {
    get {
      var value = FocusMode()
      value.isOn = defaults.object(forKey: Self.focusModeKey) as? Bool ?? value.isOn
      value.strength =
        defaults.object(forKey: Self.focusModeStrengthKey) as? Double ?? value.strength
      return value
    }
    nonmutating set {
      defaults.set(newValue.isOn, forKey: Self.focusModeKey)
      defaults.set(newValue.strength, forKey: Self.focusModeStrengthKey)
    }
  }

  /// Off until it is turned on, and then of every kind until one is left out.
  public var sync: SyncSettings {
    get {
      let leftOut = defaults.object(forKey: Self.kindsLeftOutOfSyncKey) as? [String] ?? []
      return SyncSettings(
        isOn: defaults.object(forKey: Self.syncKey) as? Bool ?? false,
        kinds: Set(SyncedKind.allCases).subtracting(leftOut.compactMap(SyncedKind.init)))
    }
    nonmutating set {
      defaults.set(newValue.isOn as Any, forKey: Self.syncKey)
      let leftOut = SyncedKind.allCases.filter { !newValue.kinds.contains($0) }
      defaults.set(leftOut.map(\.rawValue), forKey: Self.kindsLeftOutOfSyncKey)
    }
  }
}
