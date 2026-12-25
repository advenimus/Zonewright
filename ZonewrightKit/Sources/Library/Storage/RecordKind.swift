import ZoneModel

/// The kinds of record this build knows. `RecordForms` has the version of each.
package enum RecordKind: String, Sendable {
  case layout
  case layoutOrder
  case displayProfile
  case shortcut
  case activeProfile
  case settledDisplays
  case spaceLayouts
  case savedScene
  case profileScene
  case appRule
  case autoFill

  /// Whether this build can tell what a value in its own form says.
  func reads(_ value: JSONValue) -> Bool {
    switch self {
    case .layout: (try? value.decoded(as: LayoutValue.self).layout(id: LayoutID())) != nil
    case .layoutOrder: (try? value.decoded(as: LayoutOrder.self)) != nil
    case .shortcut: (try? value.decoded(as: ShortcutValue.self).choice) != nil
    case .displayProfile: (try? value.decoded(as: ProfileValue.self)) != nil
    case .activeProfile: (try? value.decoded(as: ActiveProfileValue.self)) != nil
    case .settledDisplays: (try? value.decoded(as: SettledDisplaysValue.self)) != nil
    case .spaceLayouts: (try? value.decoded(as: SpaceLayoutsValue.self)) != nil
    case .savedScene: (try? value.decoded(as: SceneValue.self).scene(id: SceneID())) != nil
    case .profileScene: (try? value.decoded(as: ProfileSceneValue.self)) != nil
    case .appRule:
      (try? value.decoded(as: AppRuleValue.self))?.rule(for: AppID(rawValue: "")) != nil
    case .autoFill: (try? value.decoded(as: AutoFillValue.self)) != nil
    }
  }
}

struct LayoutOrder: Codable {
  let ids: [String]
}

struct ProfileValue: Codable {
  /// Layout ids by display id, kept as written so that none is lost.
  var layouts: [String: String] = [:]
  /// Nil for the built-in profile until it is renamed.
  var name: String?
  /// The display ids it is for. Nil for the built-in profile.
  var displays: [String]?
}

struct ActiveProfileValue: Codable {
  let id: String
}

struct SettledDisplaysValue: Codable {
  /// Display ids.
  let displays: [String]
}

/// Those of one Space, whose id is that of the record.
struct SpaceLayoutsValue: Codable {
  /// Layout ids by display id, kept as written so that none is lost. When displays do not have
  /// separate Spaces, one Space covers several.
  let layouts: [String: String]
}
