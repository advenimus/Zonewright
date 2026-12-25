import Foundation
import ZoneModel

/// The rule of one app, whose bundle identifier is the id of the record.
struct AppRuleValue: Codable {
  private enum Action: String, Codable {
    case ignore
    case place
  }

  private let action: Action
  private let zone: UUID?
  private let display: String?

  init(_ rule: AppRule) {
    switch rule.action {
    case .ignore: (action, zone, display) = (.ignore, nil, nil)
    case .place(let zone, let display):
      (action, self.zone, self.display) = (.place, zone.rawValue, display.rawValue)
    }
  }

  /// Nil when it does not say where to place windows.
  func rule(for app: AppID) -> AppRule? {
    switch action {
    case .ignore: return AppRule(app: app, action: .ignore)
    case .place:
      guard let zone, let display else { return nil }
      return AppRule(
        app: app, action: .place(ZoneID(rawValue: zone), DisplayID(rawValue: display)))
    }
  }
}

/// Of one layout, whose id is that of the record.
struct AutoFillValue: Codable {
  let isOn: Bool
}

/// What happens to the windows of some apps, and to new windows.
extension RecordList {
  /// In the order they were made.
  var appRules: [AppRule] {
    values(of: .appRule) { id, value in
      (try? value.decoded(as: AppRuleValue.self))?.rule(for: AppID(rawValue: id))
    }.map(\.value)
  }

  mutating func put(_ rule: AppRule, _ stamp: Stamp) throws(LibraryError) {
    try put(AppRuleValue(rule), as: .appRule, id: rule.app.rawValue, stamp)
  }

  mutating func putDeleteMarker(forRuleOf app: AppID, _ stamp: Stamp) {
    putDeleteMarker(as: .appRule, id: app.rawValue, stamp)
  }

  /// The layouts that fill their empty zones with new windows. It is kept apart from the layout, so
  /// that turning it on does not change the zones.
  var autoFillLayouts: Set<LayoutID> {
    Set(
      values(of: .autoFill) { id, value in
        guard let isOn = try? value.decoded(as: AutoFillValue.self).isOn, isOn else { return nil }
        return UUID(uuidString: id).map(LayoutID.init(rawValue:))
      }.map(\.value))
  }

  mutating func put(autoFill isOn: Bool, for id: LayoutID, _ stamp: Stamp) throws(LibraryError) {
    if isOn {
      try put(AutoFillValue(isOn: true), as: .autoFill, id: id.rawValue.uuidString, stamp)
    } else {
      putDeleteMarker(as: .autoFill, id: id.rawValue.uuidString, stamp)
    }
  }
}
