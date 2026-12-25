/// What a person can choose to sync.
public enum SyncedKind: String, CaseIterable, Hashable, Sendable {
  case layouts
  case scenes
  case appRules
  case shortcuts

  var recordKinds: [RecordKind] {
    switch self {
    case .layouts: [.layout, .layoutOrder, .autoFill]
    case .scenes: [.savedScene]
    case .appRules: [.appRule]
    case .shortcuts: [.shortcut]
    }
  }
}

public struct SyncSettings: Hashable, Sendable {
  public var isOn: Bool
  public var kinds: Set<SyncedKind>

  public init(isOn: Bool = false, kinds: Set<SyncedKind> = Set(SyncedKind.allCases)) {
    self.isOn = isOn
    self.kinds = kinds
  }

  /// Empty while sync is off.
  var recordKinds: Set<RecordKind> {
    isOn ? Set(kinds.flatMap(\.recordKinds)) : []
  }
}
