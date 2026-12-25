import ZoneModel

extension Library {
  /// Saves what the person chose for each action named, all in one write. Nil takes the choice away,
  /// so the action has its default again.
  public func saveShortcuts(_ changes: [String: ShortcutChoice?]) throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      for (name, choice) in changes.sorted(by: { $0.key < $1.key }) {
        if let choice {
          if saved.shortcuts[name] != choice { try saved.put(choice, for: name, stamp) }
        } else if saved.shortcuts[name] != nil {
          saved.putDeleteMarker(forShortcut: name, stamp)
        }
      }
    }
  }

  /// Takes every choice away.
  public func resetShortcuts() throws(LibraryError) {
    try changeLayouts { saved, stamp throws(LibraryError) in
      for name in saved.shortcuts.keys.sorted() {
        saved.putDeleteMarker(forShortcut: name, stamp)
      }
    }
  }
}
