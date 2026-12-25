import ZoneModel

/// The choices of shortcut in the list, each under the name of its action.
extension RecordList {
  var shortcuts: [String: ShortcutChoice] {
    let saved = values(of: .shortcut) { _, value in
      try? value.decoded(as: ShortcutValue.self).choice
    }
    return Dictionary(uniqueKeysWithValues: saved.map { ($0.id, $0.value) })
  }

  mutating func put(_ choice: ShortcutChoice, for name: String, _ stamp: Stamp)
    throws(LibraryError)
  {
    try put(ShortcutValue(choice), as: .shortcut, id: name, stamp)
  }

  mutating func putDeleteMarker(forShortcut name: String, _ stamp: Stamp) {
    putDeleteMarker(as: .shortcut, id: name, stamp)
  }
}
