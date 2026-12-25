import Foundation
import ZoneModel

/// The editor's own choices, kept in user defaults.
struct EditorSettings: Equatable {
  static let gridRange = 1...48

  var snapsToGrid: Bool
  var columns: Int
  var rows: Int
  var unit: MeasureUnit
  var showsInspector: Bool

  private static let snapKey = "editorSnapsToGrid"
  private static let columnsKey = "editorGridColumns"
  private static let rowsKey = "editorGridRows"
  private static let unitKey = "editorUnit"
  private static let inspectorKey = "editorShowsInspector"

  init(from defaults: UserDefaults = .standard) {
    snapsToGrid = defaults.object(forKey: Self.snapKey) as? Bool ?? true
    let saved = { (key: String, fallback: Int) in
      let value = defaults.object(forKey: key) as? Int ?? fallback
      return Self.gridRange.contains(value) ? value : fallback
    }
    columns = saved(Self.columnsKey, 12)
    rows = saved(Self.rowsKey, 6)
    unit = defaults.string(forKey: Self.unitKey).flatMap(MeasureUnit.init) ?? .percent
    showsInspector = defaults.bool(forKey: Self.inspectorKey)
  }

  func save(to defaults: UserDefaults = .standard) {
    defaults.set(snapsToGrid, forKey: Self.snapKey)
    defaults.set(columns, forKey: Self.columnsKey)
    defaults.set(rows, forKey: Self.rowsKey)
    defaults.set(unit.rawValue, forKey: Self.unitKey)
    defaults.set(showsInspector, forKey: Self.inspectorKey)
  }
}
