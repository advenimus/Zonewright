public enum SyncState: Hashable, Sendable {
  case off
  case notSignedIn
  /// For a connection, or for a change to settle before it is sent.
  case waiting
  /// All of this Mac is handed to iCloud, and all that iCloud brought is on this Mac.
  case upToDate
  /// This many changes are only on this Mac, or none that can be counted when iCloud itself refused.
  case storageFull(unsent: Int, limit: StorageLimit)
  /// The library on this Mac cannot be read or written.
  case notSaved
}

/// Which of the things iCloud limits has run out.
public enum StorageLimit: Hashable, Sendable {
  /// How many there can be. What is deleted counts until its delete marker is gone, after 90 days.
  case items
  /// How much they take together. A delete makes room at once.
  case size
}
