import Arranging
import Library

extension ShortcutKeys {
  /// Each action as a row that the search of the settings can find.
  var rows: [SettingRow] {
    groups.flatMap { group in
      group.actions.map { action in
        let row = SettingRow.shortcut(action.id, action.title, in: group.title)
        return SettingRow(row.id, row.title, keywords: row.keywords + action.earlierNames)
      }
    }
  }
}
